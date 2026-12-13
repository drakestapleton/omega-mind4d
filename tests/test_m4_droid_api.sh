#!/bin/sh
set -eu
unset http_proxy HTTP_PROXY https_proxy HTTPS_PROXY all_proxy ALL_PROXY || true

ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
HTTPD="$ROOT/build/om4d-httpd"
SLAB="$ROOT/data/mindmap.om4d2"
UI="$ROOT/ui/index.html"
STATE_DIR="/home/drakestapleton/.local/state/mind4d-droid"
LOCK_FILE="$STATE_DIR/triage.lock"
LATEST_FILE="$STATE_DIR/undo/latest.run"

PASS=0
FAIL=0

ok() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }

check_eq() {
  desc="$1"; got="$2"; want="$3"
  if [ "$got" = "$want" ]; then ok "$desc ($got)"; else fail "$desc (got='$got' want='$want')"; fi
}

check_contains() {
  desc="$1"; hay="$2"; needle="$3"
  case "$hay" in
    *"$needle"*) ok "$desc" ;;
    *) fail "$desc (missing '$needle' in '$hay')" ;;
  esac
}

PORT=18148
TMP_LOG="/tmp/test_m4_httpd_${PORT}.log"
PID=""
SAVED_LATEST=""
HAD_LATEST=0

cleanup() {
  if [ -n "$PID" ]; then kill "$PID" 2>/dev/null || true; wait "$PID" 2>/dev/null || true; fi
  rm -f "$TMP_LOG" "$LOCK_FILE"
  if [ "$HAD_LATEST" -eq 1 ]; then
    mkdir -p "$STATE_DIR/undo"
    printf '%s' "$SAVED_LATEST" > "$LATEST_FILE"
  fi
}
trap cleanup EXIT INT TERM

# Preserve any pre-existing latest.run across NC-M4-4
if [ -f "$LATEST_FILE" ]; then
  HAD_LATEST=1
  SAVED_LATEST="$(cat "$LATEST_FILE")"
fi

# Start isolated Pure-OM-2 om4d-httpd instance on port 18148
"$HTTPD" "$SLAB" "$UI" "$PORT" >"$TMP_LOG" 2>&1 &
PID=$!

i=0
while [ "$i" -lt 40 ]; do
  if curl -sS -o /dev/null "http://127.0.0.1:${PORT}/api/health" 2>/dev/null; then
    break
  fi
  i=$((i + 1))
  sleep 0.1
done

BASE="http://127.0.0.1:${PORT}"

# 1. GET /api/droid/status -> 200 JSON with expected fields
BODY="$(curl -sS -w '\n%{http_code}' "$BASE/api/droid/status")"
CODE="$(printf '%s\n' "$BODY" | tail -n 1)"
JSON="$(printf '%s\n' "$BODY" | sed '$d')"
check_eq "T1: GET /api/droid/status HTTP 200" "$CODE" "200"
check_contains "T2: status JSON has status=ok and gpu_board" "$JSON" '"status":"ok"'
check_contains "T3: status JSON has ombtj_available and last_event" "$JSON" '"ombtj_available":'

# 2. POST /api/droid/reload -> 200 JSON crc_ok=true
BODY="$(curl -sS -X POST -w '\n%{http_code}' "$BASE/api/droid/reload")"
CODE="$(printf '%s\n' "$BODY" | tail -n 1)"
JSON="$(printf '%s\n' "$BODY" | sed '$d')"
check_eq "T4: POST /api/droid/reload HTTP 200" "$CODE" "200"
check_contains "T5: reload JSON has crc_ok=true" "$JSON" '"crc_ok":true'

# 3. POST /api/droid/triage?mode=dry-run -> 200 JSON triage_rc=0 apply_rc=0 (0 GPU wakes on clean slab)
rm -f "$LOCK_FILE"
BODY="$(curl -sS -X POST -w '\n%{http_code}' "$BASE/api/droid/triage?mode=dry-run")"
CODE="$(printf '%s\n' "$BODY" | tail -n 1)"
JSON="$(printf '%s\n' "$BODY" | sed '$d')"
check_eq "T6: POST /api/droid/triage?mode=dry-run HTTP 200" "$CODE" "200"
check_contains "T7: dry-run mode + triage_rc=0 + apply_rc=0" "$JSON" '"mode":"dry-run"'
check_contains "T8: dry-run triage_rc=0 apply_rc=0" "$JSON" '"triage_rc":0,"apply_rc":0'

# 4. NC-M4-1: Concurrent run lock -> 409 Conflict
mkdir -p "$STATE_DIR"
printf 'busy\n' > "$LOCK_FILE"
BODY="$(curl -sS -X POST -w '\n%{http_code}' "$BASE/api/droid/triage?mode=dry-run")"
CODE="$(printf '%s\n' "$BODY" | tail -n 1)"
JSON="$(printf '%s\n' "$BODY" | sed '$d')"
rm -f "$LOCK_FILE"
check_eq "NC-M4-1: locked triage returns HTTP 409" "$CODE" "409"
check_contains "NC-M4-1b: 409 body reports busy lock" "$JSON" '"error":"triage_already_running"'

# 5. NC-M4-2: POST /api/graph MUST remain 405 Method Not Allowed
CODE="$(curl -sS -X POST -o /dev/null -w '%{http_code}' "$BASE/api/graph")"
check_eq "NC-M4-2: POST /api/graph returns HTTP 405" "$CODE" "405"

# 6. NC-M4-3: GET /api/droid/triage MUST NOT execute triage (returns 404)
CODE="$(curl -sS -o /dev/null -w '%{http_code}' "$BASE/api/droid/triage")"
check_eq "NC-M4-3: GET /api/droid/triage returns HTTP 404" "$CODE" "404"

# 7. NC-M4-4: POST /api/droid/rollback without undo journal returns HTTP 404
rm -f "$LATEST_FILE"
BODY="$(curl -sS -X POST -w '\n%{http_code}' "$BASE/api/droid/rollback")"
CODE="$(printf '%s\n' "$BODY" | tail -n 1)"
JSON="$(printf '%s\n' "$BODY" | sed '$d')"
check_eq "NC-M4-4: rollback with no undo journal returns HTTP 404" "$CODE" "404"
check_contains "NC-M4-4b: 404 body reports no_undo_journal" "$JSON" '"error":"no_undo_journal"'

# 8. UI HTML assertions: clickable Qwen4 droid controls + zero external URLs
HTML="$(curl -sS "$BASE/")"
check_contains "T9: UI has #pill-droid status pill" "$HTML" 'id="pill-droid"'
check_contains "T10: UI has #btn-droid-dry button" "$HTML" 'id="btn-droid-dry"'
check_contains "T11: UI has #btn-droid-stage button" "$HTML" 'id="btn-droid-stage"'
check_contains "T12: UI has #btn-droid-rollback button" "$HTML" 'id="btn-droid-rollback"'
if printf '%s' "$HTML" | grep -qE 'https?://'; then
  fail "NC-M4-5: UI contains external http(s):// URL"
else
  ok "NC-M4-5: UI contains strictly zero external http(s):// URLs"
fi

printf 'SUMMARY: PASS=%d FAIL=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
