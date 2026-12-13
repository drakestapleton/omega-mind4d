#!/usr/bin/env sh
# M5 End-to-End Qualification Suite: Pure-OM-2 mind4d-triage-droid + aien-supervise
# Tests TinyStories refusal, BOARD.md deferral, drift detection -> Qwen4 cascade ->
# zero-Lean Evidentia OMEV01/OMEC01 gate -> OMBTJ01 seal -> droid/* branch staging ->
# live HTTP reload -> zero-GPU idle second poll -> exact OMBTJ01 rollback.
set -eu
unset http_proxy HTTP_PROXY https_proxy HTTPS_PROXY all_proxy ALL_PROXY || true

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OMC="/home/drakestapleton/omega-mv/seed/out/omc"
INSPECTOR="/home/drakestapleton/.local/bin/omega-inspector"
BIN="$REPO_ROOT/build/mind4d-triage-droid"
APPLY_BIN="$REPO_ROOT/build/mind4d-apply"

PASS=0
FAIL=0
TMPD="$(mktemp -d)"
MOCK_PID=""
HTTPD_PID=""

cleanup() {
  if [ -n "$MOCK_PID" ]; then kill "$MOCK_PID" >/dev/null 2>&1 || true; fi
  if [ -n "$HTTPD_PID" ]; then kill "$HTTPD_PID" >/dev/null 2>&1 || true; fi
  rm -rf "$TMPD"
}
trap cleanup EXIT INT TERM

ok() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }

# 1. Static hazard scan & Pure-OM-2 compile
if timeout 60s "$INSPECTOR" scan --strict "$REPO_ROOT/om/mind4d_watch_droid.om" --json > "$TMPD/insp.json" 2>&1 \
   && grep -q '"verdict":"CLEAN"' "$TMPD/insp.json" \
   && grep -q '"call_cycles":0' "$TMPD/insp.json" \
   && grep -q '"reg_over":0' "$TMPD/insp.json"; then
  ok "T1: omega-inspector --strict CLEAN on om/mind4d_watch_droid.om (call_cycles=0, reg_over=0)"
else
  bad "T1: omega-inspector failed on om/mind4d_watch_droid.om"
fi

if timeout 60s "$OMC" < "$REPO_ROOT/om/mind4d_watch_droid.om" > "$BIN.tmp" \
   && chmod +x "$BIN.tmp" && mv -f "$BIN.tmp" "$BIN"; then
  ok "T2: compiled Pure-OM-2 build/mind4d-triage-droid via pinned omc"
else
  bad "T2: failed to compile build/mind4d-triage-droid"
fi

# 2. NC-M5-1: TinyStories port 18097 strictly refused (rc=77)
set +e
"$BIN" --once "$REPO_ROOT" --state-dir "$TMPD/st_ts" --gpu-port 18097 > "$TMPD/ts.out" 2>&1
TS_RC=$?
set -e
if [ "$TS_RC" -eq 77 ] && grep -q 'T-002 ocb2:077 w=tinystories_refused' "$TMPD/st_ts/events.omw"; then
  ok "NC-M5-1: TinyStories --gpu-port 18097 refused fail-closed (rc=77, T-002 ocb2:077)"
else
  bad "NC-M5-1: expected rc=77, got rc=$TS_RC"
fi

# 3. Build isolated scratch git repo with injected active Z_4 duplicate contradicts edge
SCRATCH="$TMPD/repo"
STATE="$TMPD/state"
BOARD="$TMPD/BOARD.md"
mkdir -p "$SCRATCH" "$STATE"
cp -a "$REPO_ROOT/build" "$SCRATCH/build"
cp -a "$REPO_ROOT/shards" "$SCRATCH/shards"
cp -a "$REPO_ROOT/data" "$SCRATCH/data"
cp -a "$REPO_ROOT/proofs" "$SCRATCH/proofs"
cp -a "$REPO_ROOT/ui" "$SCRATCH/ui"
cp -a "$REPO_ROOT/om" "$SCRATCH/om"
mkdir -p "$SCRATCH/scripts"
if [ -f "$REPO_ROOT/scripts/ingest_repos.sh" ]; then
  cp -a "$REPO_ROOT/scripts/ingest_repos.sh" "$SCRATCH/scripts/"
fi

# Inject a duplicate contradicts edge (covered by real provenance + parallel depends-on)
printf 'mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet\tmm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w\tcontradicts\t950\t2\tfile:/home/drakestapleton/mindmap/notes/2026-10-21-35b-4-bit-experts-not-accurate-enough-yet.md#L4\n' >> "$SCRATCH/shards/edges_mindmap.tsv"

# Initialize scratch git repo on main so droid/* branch staging is verified cleanly
git -C "$SCRATCH" init -q -b main
git -C "$SCRATCH" config user.email "droid-test@local"
git -C "$SCRATCH" config user.name "Droid Test"
git -C "$SCRATCH" add shards data proofs
git -C "$SCRATCH" commit -q -m "scratch baseline with injected Z_4 duplicate contradicts"
MAIN_HEAD_BEFORE="$(git -C "$SCRATCH" rev-parse main)"
EDGE_SHA_BEFORE="$(sha256sum "$SCRATCH/shards/edges_mindmap.tsv" | awk '{print $1}')"
SLAB_SHA_BEFORE="$(sha256sum "$SCRATCH/data/mindmap.om4d2" | awk '{print $1}')"

# Start isolated Pure-OM-2 om4d-httpd on port 18149
HTTPD_PORT=18149
"$SCRATCH/build/om4d-httpd" "$SCRATCH/data/mindmap.om4d2" "$SCRATCH/ui/index.html" "$HTTPD_PORT" > "$TMPD/httpd.log" 2>&1 &
HTTPD_PID=$!
sleep 0.4

# Start deterministic mock Qwen4 OpenAI-compatible endpoint on 18159
MOCK_PORT=18159
HITS_FILE="$TMPD/mock_hits.txt"
printf '0' > "$HITS_FILE"
node -e '
const http = require("http");
const fs = require("fs");
let hits = 0;
const srv = http.createServer((req, res) => {
  let body = "";
  req.on("data", c => body += c);
  req.on("end", () => {
    hits++;
    fs.writeFileSync(process.argv[1], String(hits));
    let reply = "VERDICT: KEEP_GENUINE_OPEN";
    if (body.includes("35b-4-bit-experts")) {
      reply = "<think>checking source</think>VERDICT: REMOVE_DUPLICATE_CONTRADICTS";
    }
    const out = JSON.stringify({ choices: [{ message: { content: reply } }] });
    res.writeHead(200, { "Content-Type": "application/json", "Content-Length": Buffer.byteLength(out) });
    res.end(out);
  });
});
srv.listen(Number(process.argv[2]), "127.0.0.1");
' "$HITS_FILE" "$MOCK_PORT" &
MOCK_PID=$!
sleep 0.3

# 4. NC-M5-2: Active BOARD.md GPU CLAIM defers cleanly (rc=75, 0 LLM hits, last_state.fnv NOT written)
printf '2026-12-13T10:00:00Z CLAIM other-lane: live GB10 run\n' > "$BOARD"
set +e
"$BIN" --once "$SCRATCH" --state-dir "$STATE" --board "$BOARD" --gpu-port "$MOCK_PORT" --cpu-port "$MOCK_PORT" --httpd-port "$HTTPD_PORT" --no-sync-repos > "$TMPD/defer.out" 2>&1
DEF_RC=$?
set -e
HITS_AFTER_DEF="$(cat "$HITS_FILE")"
if [ "$DEF_RC" -eq 75 ] && [ "$HITS_AFTER_DEF" = "0" ] && [ ! -f "$STATE/last_state.fnv" ] \
   && grep -q 'T-002 ocb2:075 w=defer_board' "$STATE/events.omw"; then
  ok "NC-M5-2: BOARD.md GPU CLAIM defers fail-closed (rc=75, 0 LLM hits, last_state.fnv untouched)"
else
  bad "NC-M5-2: def_rc=$DEF_RC hits=$HITS_AFTER_DEF fnv_exists=$([ -f "$STATE/last_state.fnv" ] && echo 1 || echo 0)"
fi

# 5. Release BOARD.md -> run full E2E autonomous cycle under ZERO-LEAN PATH=/usr/bin:/bin
printf '2026-12-13T10:01:00Z RELEASE other-lane: done\n' >> "$BOARD"
E2E_OUT="$(env PATH=/usr/bin:/bin "$BIN" --once "$SCRATCH" --state-dir "$STATE" --board "$BOARD" --gpu-port "$MOCK_PORT" --cpu-port "$MOCK_PORT" --httpd-port "$HTTPD_PORT" --no-sync-repos)"
HITS_AFTER_E2E="$(cat "$HITS_FILE")"
MAIN_HEAD_AFTER="$(git -C "$SCRATCH" rev-parse main)"
DROID_BRANCH="$(git -C "$SCRATCH" branch --list 'droid/mind4d-triage-watch_*' | tr -d ' *' | head -n 1)"
LATEST_RUN="$(cat "$STATE/undo/latest.run" 2>/dev/null || true)"

if printf '%s\n' "$E2E_OUT" | grep -q '^WATCH_OK status=APPLIED actionable=1 state_fnv=' \
   && [ "$HITS_AFTER_E2E" -ge 1 ]; then
  ok "T3: Zero-Lean E2E cycle resolved injected Z_4 duplicate edge ($E2E_OUT, llm_hits=$HITS_AFTER_E2E)"
else
  bad "T3: unexpected E2E output: $E2E_OUT (hits=$HITS_AFTER_E2E)"
fi

if [ "$MAIN_HEAD_BEFORE" = "$MAIN_HEAD_AFTER" ] && [ -n "$DROID_BRANCH" ]; then
  ok "T4: main branch untouched ($MAIN_HEAD_AFTER) and verified fix staged on $DROID_BRANCH"
else
  bad "T4: main_before=$MAIN_HEAD_BEFORE main_after=$MAIN_HEAD_AFTER droid_branch='$DROID_BRANCH'"
fi

if [ -n "$LATEST_RUN" ] && [ -f "$STATE/undo/${LATEST_RUN}.ombtj" ] \
   && [ -f "$STATE/undo/${LATEST_RUN}.omec" ] && [ -f "$STATE/undo/${LATEST_RUN}.emanifest" ] \
   && env PATH=/usr/bin:/bin /home/drakestapleton/workspace/omega-evidentia/build/evidentia_cert verify "$STATE/undo/${LATEST_RUN}.omec" "$STATE/undo/${LATEST_RUN}.emanifest" | grep -q 'EVIDENTIA_CERT_VERIFY_PASS'; then
  ok "T5: OMBTJ01 journal ($LATEST_RUN.ombtj) + zero-Lean OMEC01 certificate verified"
else
  bad "T5: missing/invalid OMBTJ01 or OMEC01 artifacts (latest='$LATEST_RUN')"
fi

# 6. Second --once poll on clean post-apply state => IDLE with ZERO additional LLM calls!
IDLE_OUT="$(env PATH=/usr/bin:/bin "$BIN" --once "$SCRATCH" --state-dir "$STATE" --board "$BOARD" --gpu-port "$MOCK_PORT" --cpu-port "$MOCK_PORT" --httpd-port "$HTTPD_PORT" --no-sync-repos)"
HITS_AFTER_IDLE="$(cat "$HITS_FILE")"
if printf '%s\n' "$IDLE_OUT" | grep -q '^WATCH_OK status=IDLE gpu_wakes=0 state_fnv=' \
   && [ "$HITS_AFTER_IDLE" = "$HITS_AFTER_E2E" ]; then
  ok "T6: Second poll is Tier-0 IDLE with 0 additional LLM/GPU wakes (hits=$HITS_AFTER_IDLE)"
else
  bad "T6: idle_out='$IDLE_OUT' hits_before=$HITS_AFTER_E2E hits_after=$HITS_AFTER_IDLE"
fi

# 7. OMBTJ01 Rollback restores pre-run shards & slab 100% bit-exact
"$APPLY_BIN" rollback "$SCRATCH" "$STATE/undo/${LATEST_RUN}.ombtj" > "$TMPD/rb.out" 2>&1
EDGE_SHA_RB="$(sha256sum "$SCRATCH/shards/edges_mindmap.tsv" | awk '{print $1}')"
SLAB_SHA_RB="$(sha256sum "$SCRATCH/data/mindmap.om4d2" | awk '{print $1}')"
if [ "$EDGE_SHA_RB" = "$EDGE_SHA_BEFORE" ] && [ "$SLAB_SHA_RB" = "$SLAB_SHA_BEFORE" ]; then
  ok "T7: OMBTJ01 rollback restored shards & slab 100% bit-exact"
else
  bad "T7: rollback SHA mismatch (edge: $EDGE_SHA_RB vs $EDGE_SHA_BEFORE, slab: $SLAB_SHA_RB vs $SLAB_SHA_BEFORE)"
fi

# 8. Live aien-supervise service check (zero cron, zero new systemd units)
SUP_OUT="$(/home/drakestapleton/.local/bin/aien-supervise status mind4d-triage 2>&1 || true)"
if printf '%s\n' "$SUP_OUT" | grep -q 'mind4d-triage state=running' \
   && printf '%s\n' "$SUP_OUT" | grep -q 'healthy=1'; then
  ok "T8: Live aien-supervise mind4d-triage service is running & healthy=1"
else
  bad "T8: aien-supervise mind4d-triage not healthy: $SUP_OUT"
fi

printf 'M5_WATCH_E2E_SUMMARY: pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
