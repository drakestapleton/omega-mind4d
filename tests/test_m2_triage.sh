#!/usr/bin/env sh
# M2 Positive & Negative Control Suite: Pure-OM-2 mind4d-triage (Tier 0 -> :18098 CPU -> :18090 Qwen4)
# Usage: sh tests/test_m2_triage.sh [--live-qwen4]
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OMC="/home/drakestapleton/omega-mv/seed/out/omc"
INSPECTOR="/home/drakestapleton/.local/bin/omega-inspector"
BIN="$REPO_ROOT/build/mind4d-triage"
LIVE_QWEN4=0
if [ "${1:-}" = "--live-qwen4" ]; then
  LIVE_QWEN4=1
fi

PASS=0
FAIL=0
TMPD="$(mktemp -d)"
MOCK_PID=""
cleanup() {
  if [ -n "$MOCK_PID" ]; then kill "$MOCK_PID" >/dev/null 2>&1 || true; fi
  rm -rf "$TMPD"
}
trap cleanup EXIT

ok() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }

expect_rc() {
  desc="$1"
  want="$2"
  shift 2
  set +e
  "$@" > "$TMPD/cmd.out" 2>&1
  got=$?
  set -e
  if [ "$got" -eq "$want" ]; then
    ok "$desc (rc=$got)"
  else
    bad "$desc (expected rc=$want got rc=$got): $(head -n 3 "$TMPD/cmd.out" 2>/dev/null || true)"
  fi
}

# 1. Static hazard scan & Pure-OM-2 compile
if timeout 60s "$INSPECTOR" scan --strict "$REPO_ROOT/om/mind4d_triage.om" --json > "$TMPD/insp.json" 2>&1 \
   && grep -q '"verdict":"CLEAN"' "$TMPD/insp.json" \
   && grep -q '"call_cycles":0' "$TMPD/insp.json" \
   && grep -q '"reg_over":0' "$TMPD/insp.json"; then
  ok "omega-inspector --strict CLEAN on om/mind4d_triage.om (call_cycles=0, reg_over=0)"
else
  bad "omega-inspector failed on om/mind4d_triage.om"
fi

if timeout 60s "$OMC" < "$REPO_ROOT/om/mind4d_triage.om" > "$BIN.tmp" \
   && chmod +x "$BIN.tmp" && mv -f "$BIN.tmp" "$BIN"; then
  ok "compiled Pure-OM-2 build/mind4d-triage via pinned omc"
else
  bad "failed to compile build/mind4d-triage"
fi

# 2. NC-M2-1: TinyStories port 18097 strictly forbidden (rc=77)
expect_rc "NC-M2-1a: --cpu-port 18097 (TinyStories) refused fail-closed" 77 "$BIN" "$REPO_ROOT" "$TMPD/p.tsv" --cpu-port 18097 --events "$TMPD/e.omw"
expect_rc "NC-M2-1b: --gpu-port 18097 (TinyStories) refused fail-closed" 77 "$BIN" "$REPO_ROOT" "$TMPD/p.tsv" --gpu-port 18097 --events "$TMPD/e.omw"

# 3. Clean live repo => 0 active cycle edges, 0 GPU wakes, T-002 ocb2:000
CLEAN_OUT="$("$BIN" "$REPO_ROOT" "$TMPD/clean.tsv" --board "$TMPD/empty_board.md" --events "$TMPD/clean.omw")"
if printf '%s\n' "$CLEAN_OUT" | grep -q 'active_cycle_edges=0 proposals=0 actionable=0 cpu_calls=0 gpu_wakes=0' \
   && grep -q '^T-002 ocb2:000 ' "$TMPD/clean.omw"; then
  ok "Clean live repo stays Tier-0 (0 GPU wakes, 0 LLM calls, T-002 ocb2:000)"
else
  bad "Clean live repo unexpected output: $CLEAN_OUT"
fi

# 4. Build scratch fixture with 4 active cycle edges:
#    (a) 35B duplicate contradicts (with parallel depends-on + real primary source)
#    (b) paused-67-69 -> paper67 contradicts (real DIRECTION.md#L74)
#    (c) planted edge with missing local provenance file (must fail-closed MISSING_PROVENANCE)
#    (d) planted genuine contradiction with real source saying genuine conflict (must stay KEEP_GENUINE_OPEN)
mkdir -p "$TMPD/fix/shards"
cp "$REPO_ROOT"/shards/nodes_*.tsv "$TMPD/fix/shards/"
cp "$REPO_ROOT"/shards/edges_*.tsv "$TMPD/fix/shards/"
printf 'Genuine unresolved conflict: hardware driver A and driver B cannot share BAR0 concurrently.\n' > "$TMPD/genuine_conflict.md"

cat <<EOF >> "$TMPD/fix/shards/edges_mindmap.tsv"
mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet	mm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w	contradicts	950	2	file:/home/drakestapleton/mindmap/notes/2026-10-21-35b-4-bit-experts-not-accurate-enough-yet.md#L4
mm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w	mm:2026-10-24-the-spark-shaped-model-one-bus-shaped-serving-mode	contradicts	900	2	file:$TMPD/does_not_exist_provenance.md#L1
mm:2026-10-24-q36-decode-ceiling-2026-10-24-the-35b-runs-at-52-6	mm:2026-10-24-the-spark-shaped-model-one-bus-shaped-serving-mode	contradicts	900	2	file:$TMPD/genuine_conflict.md#L1
EOF

# 5. NC-M2-2: Active GPU CLAIM in BOARD.md blocks triage fail-closed (rc=75, 0 GPU wakes, T-002 ocb2:075)
printf '2026-12-13T04:00:00Z CLAIM other-lane: live GB10 run\n' > "$TMPD/claimed_board.md"
expect_rc "NC-M2-2: Active GPU CLAIM in BOARD.md blocks GPU wake fail-closed" 75 \
  "$BIN" "$TMPD/fix" "$TMPD/blk.tsv" --board "$TMPD/claimed_board.md" --events "$TMPD/blk.omw"
if grep -q '^T-002 ocb2:075 ' "$TMPD/blk.omw"; then
  ok "BOARD.md block logged non-English Omegese T-002 ocb2:075"
else
  bad "Missing T-002 ocb2:075 event"
fi

# 6. Deterministic mock LLM verification: tests fail-closed rejection of hallucinated supersede target & valid verdicts
node -e '
const http = require("http");
const fs = require("fs");
let gpuHits = 0;
const srv = http.createServer((req, res) => {
  let body = "";
  req.on("data", c => body += c);
  req.on("end", () => {
    gpuHits++;
    let reply = "VERDICT: KEEP_GENUINE_OPEN";
    if (body.includes("35b-4-bit-experts")) {
      reply = "<think>checking source</think>VERDICT: REMOVE_DUPLICATE_CONTRADICTS";
    } else if (body.includes("genuine_conflict") || body.includes("q36-decode-ceiling")) {
      // Deliberately return hallucinated supersede slug to test fail-closed post-validation!
      reply = "VERDICT: SUPERSEDE nonexistent:hallucinated-node-999";
    }
    const out = JSON.stringify({ choices: [{ message: { content: reply } }] });
    res.writeHead(200, { "Content-Type": "application/json", "Content-Length": Buffer.byteLength(out) });
    res.end(out);
    fs.writeFileSync(process.argv[1], String(gpuHits));
  });
});
srv.listen(18194, "127.0.0.1");
' "$TMPD/mock_hits.txt" &
MOCK_PID=$!
sleep 0.4

printf '2026-12-13T04:00:00Z CLAIM cpu-only: No GPU\n' > "$TMPD/free_board.md"
MOCK_OUT="$("$BIN" "$TMPD/fix" "$TMPD/mock_props.tsv" --board "$TMPD/free_board.md" --cpu-port 18098 --gpu-port 18194 --events "$TMPD/mock.omw")"
if printf '%s\n' "$MOCK_OUT" | grep -q 'TRIAGE_OK ' \
   && grep -q '35b-4-bit-experts.*REMOVE_DUPLICATE_CONTRADICTS' "$TMPD/mock_props.tsv" \
   && grep -q 'KEEP_GENUINE_OPEN.*does_not_exist_provenance.*MISSING_PROVENANCE' "$TMPD/mock_props.tsv" \
   && grep -q 'KEEP_GENUINE_OPEN.*genuine_conflict.*INVALID_SUPERSEDE_TARGET' "$TMPD/mock_props.tsv" \
   && grep -q 'CLAIM mind4d-triage-droid' "$TMPD/free_board.md" \
   && grep -q 'RELEASE mind4d-triage-droid' "$TMPD/free_board.md" \
   && grep -q '^T-002 ocb2:200 ' "$TMPD/mock.omw"; then
  ok "Tiered cascade + fail-closed post-validation PASS (duplicate accepted, missing prov refused, hallucinated supersede rejected, BOARD CLAIM/RELEASE posted)"
else
  bad "Mock cascade verification failed: $MOCK_OUT | $(cat "$TMPD/mock_props.tsv" 2>/dev/null || true)"
fi

kill "$MOCK_PID" >/dev/null 2>&1 || true
MOCK_PID=""

# 6b. NC-M2-3: HTTP 503 backend failure degrades fail-closed to KEEP_GENUINE_OPEN (LLM_UNREACHABLE)
node -e '
const http = require("http");
http.createServer((req, res) => {
  let b = ""; req.on("data", c => b += c); req.on("end", () => {
    const out = JSON.stringify({ error: "gpu backend boot error" });
    res.writeHead(503, { "Content-Type": "application/json", "Content-Length": Buffer.byteLength(out) });
    res.end(out);
  });
}).listen(18197, "127.0.0.1");
' &
MOCK_PID=$!
sleep 0.3
printf '2026-12-13T04:00:00Z CLAIM cpu-only: No GPU\n' > "$TMPD/b503.md"
OUT503="$("$BIN" "$TMPD/fix" "$TMPD/p503.tsv" --board "$TMPD/b503.md" --cpu-port 18098 --gpu-port 18197 --events "$TMPD/e503.omw")"
if printf '%s\n' "$OUT503" | grep -q 'actionable=0.*gpu_wakes=0' \
   && grep -q 'KEEP_GENUINE_OPEN.*35b-4-bit-experts.*LLM_UNREACHABLE' "$TMPD/p503.tsv" \
   && grep -q 'RELEASE mind4d-triage-droid' "$TMPD/b503.md"; then
  ok "NC-M2-3: HTTP 503 backend error fails closed (LLM_UNREACHABLE, actionable=0, BOARD RELEASE posted)"
else
  bad "NC-M2-3 failed: $OUT503 | $(cat "$TMPD/p503.tsv" 2>/dev/null || true)"
fi
kill "$MOCK_PID" >/dev/null 2>&1 || true
MOCK_PID=""

# 7. Optional LIVE Qwen4 (127.0.0.1:18090 qwen4-35b-a3b-om2) verification on scratch fixture
if [ "$LIVE_QWEN4" -eq 1 ]; then
  LIVE_OUT="$(timeout 120s "$BIN" "$TMPD/fix" "$TMPD/live_q4_props.tsv" --board /home/drakestapleton/handoffs/BOARD.md --cpu-port 18098 --gpu-port 18090 --model qwen4-35b-a3b-om2 --events "$TMPD/live_q4.omw" --max-edges 3)"
  printf 'LIVE_QWEN4_OUT: %s\n' "$LIVE_OUT"
  cat "$TMPD/live_q4_props.tsv"
  if printf '%s\n' "$LIVE_OUT" | grep -q 'TRIAGE_OK ' \
     && printf '%s\n' "$LIVE_OUT" | grep -q 'gpu_wakes=[1-9]' \
     && grep -q 'does_not_exist_provenance.*KEEP_GENUINE_OPEN.*MISSING_PROVENANCE' "$TMPD/live_q4_props.tsv" \
     && grep -q 'genuine_conflict.*KEEP_GENUINE_OPEN' "$TMPD/live_q4_props.tsv"; then
    ok "LIVE Qwen4 (127.0.0.1:18090 qwen4-35b-a3b-om2) end-to-end verification PASS (genuine conflict preserved, missing provenance refused)"
  else
    bad "LIVE Qwen4 verification failed: $LIVE_OUT"
  fi
fi

printf '\nM2_TRIAGE_SUMMARY: pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
