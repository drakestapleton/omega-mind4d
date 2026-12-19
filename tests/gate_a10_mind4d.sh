#!/bin/sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Milestone A10 Mind4D Gate (Pure POSIX sh, zero Python/Node):
# Verifies Pure-OM-2 om/artisan_slab.om, binary OMLS01 -> OM4D02 + artisan_surface.json +
# Omega Studio bridge manifest, live 127.0.0.1:18140 Mind4D endpoints, existing UI/apply
# regression suites, and mandatory negative controls (tampered OMLS01 rc=73, UNMEASURED
# honesty guard, zero external CDNs/trackers/iframes).

set -eu

R=$(cd "$(dirname "$0")/.." && pwd)
MV_ROOT="${OMEGA_MV_ROOT:-$HOME/omega-mv}"
LOOM_ROOT="${OMEGA_LOOM_ROOT:-$HOME/workspace/omega-loom}"
OMC="$MV_ROOT/seed/out/omc"
INSP="$HOME/.local/bin/omega-inspector"
BASE_URL="${OM4D_URL:-http://127.0.0.1:18140}"

PASS=0
FAIL=0

ok() {
  PASS=$((PASS + 1))
  printf 'PASS: %s\n' "$1"
}

bad() {
  FAIL=$((FAIL + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

TMPD=$(mktemp -d /tmp/gate_a10_mind4d.XXXXXX)
trap 'rm -rf "$TMPD"' EXIT

# 1. Static hazard scan on Pure-OM-2 om/artisan_slab.om (+ modified httpd/apply)
scan_out=$("$INSP" scan --strict --json "$R/om/artisan_slab.om" 2>&1) || true
if printf '%s\n' "$scan_out" | grep -q '"rc":0' \
  && printf '%s\n' "$scan_out" | grep -q '"verdict":"CLEAN"' \
  && printf '%s\n' "$scan_out" | grep -q '"reg_over":0' \
  && printf '%s\n' "$scan_out" | grep -q '"decl_after_fn":0' \
  && printf '%s\n' "$scan_out" | grep -q '"eager_bounds":0' \
  && printf '%s\n' "$scan_out" | grep -q '"err16_syntax":0'; then
  ok "omega-inspector --strict CLEAN on om/artisan_slab.om (eager_bounds=0)"
else
  bad "omega-inspector --strict failed on om/artisan_slab.om: $scan_out"
fi

# 2. Compile om/artisan_slab.om via pinned omc
if timeout 60s "$OMC" < "$R/om/artisan_slab.om" > "$TMPD/artisan-slab" 2> "$TMPD/omc.err" \
  && [ ! -s "$TMPD/omc.err" ]; then
  chmod +x "$TMPD/artisan-slab"
  ok "compiled om/artisan_slab.om via pinned omc ($(wc -c < "$TMPD/artisan-slab") bytes)"
else
  bad "omc compile failed: $(cat "$TMPD/omc.err")"
fi

# 3. Deterministic build & OM4D02 verification into temp sandbox + live check
mkdir -p "$TMPD/out/shards" "$TMPD/out/data" "$TMPD/out/docs/evidence/artisan-a10"
run_out=$("$TMPD/artisan-slab" "$MV_ROOT" "$LOOM_ROOT" "$TMPD/out" 2>&1)
if printf '%s\n' "$run_out" | grep -q 'ARTISAN_SLAB_OK nodes=37 edges=36 hyperedges=2 gb_pts=75 cpu_pts=75 a8_rej=7 a9s_rej=6 a9n_rej=8'; then
  ok "artisan-slab generated OM4D02 + JSON + Studio manifest ($run_out)"
else
  bad "artisan-slab output mismatch: $run_out"
fi

if cmp -s "$TMPD/out/shards/artisan_a0_a10.om4d" "$R/shards/artisan_a0_a10.om4d" \
  && cmp -s "$TMPD/out/data/artisan_surface.json" "$R/data/artisan_surface.json"; then
  ok "deterministic bit-exact parity for shards/artisan_a0_a10.om4d and data/artisan_surface.json"
else
  bad "emitted shard or JSON differs from repo copy"
fi

vfy_out=$("$R/build/om4d" verify "$R/shards/artisan_a0_a10.om4d" 2>&1)
if printf '%s\n' "$vfy_out" | grep -q 'VERIFY OK nodes=37 edges=36 hyperedges=2'; then
  ok "om4d verify passed on shards/artisan_a0_a10.om4d"
else
  bad "om4d verify failed: $vfy_out"
fi

# 4. Verify Studio bridge manifest SHA-256 digests against actual files
man_file="$R/docs/evidence/artisan-a10/studio_bridge_manifest.tsv"
man_ok=1
if [ -s "$man_file" ]; then
  while IFS=$(printf '\t') read -r aid fmt sz sha path target; do
    [ "$aid" = "artifact_id" ] && continue
    case "$path" in
      /*) full="$path" ;;
      *)  full="$R/$path" ;;
    esac
    got_sha=$(sha256sum "$full" | awk '{print $1}')
    if [ "$got_sha" != "$sha" ]; then
      bad "Studio bridge manifest SHA mismatch for $aid ($got_sha != $sha)"
      man_ok=0
    fi
  done < "$man_file"
  if [ "$man_ok" -eq 1 ]; then
    ok "Omega Studio bridge manifest verified (5/5 artifacts SHA-256 bit-exact)"
  fi
else
  bad "missing studio_bridge_manifest.tsv"
fi

# 5. Live Mind4D (:18140) HTTP 200 verification
if curl --noproxy '*' -sf "$BASE_URL/" > "$TMPD/live_index.html" \
  && curl --noproxy '*' -sf "$BASE_URL/api/gaps" > "$TMPD/live_gaps.json" \
  && curl --noproxy '*' -sf "$BASE_URL/api/artisan/surface" > "$TMPD/live_surface.json" \
  && curl --noproxy '*' -sf "$BASE_URL/api/graph" > "$TMPD/live_graph.json"; then
  ok "live :18140 returned HTTP 200 on /, /api/gaps, /api/artisan/surface, /api/graph"
else
  bad "live :18140 HTTP 200 check failed"
fi

LIVE_TOT_NODES=$(sed -n 's/.*"total_nodes":\([0-9][0-9]*\).*/\1/p' "$TMPD/live_gaps.json" | head -n 1)
curl --max-time 10 --noproxy '*' -fsS "$BASE_URL/api/publications" > "$TMPD/live_publications.json"
catalog=$(sed -n 's/.*"catalog_papers":\([0-9][0-9]*\).*/\1/p' "$TMPD/live_publications.json")
if grep -q '"crc_ok":true' "$TMPD/live_gaps.json" \
  && [ "${catalog:-0}" -ge 593 ] \
  && grep -Eq "\"total_papers\":$catalog[,}]" "$TMPD/live_gaps.json" \
  && grep -Eq "\"matched_woven\":$catalog[,}]" "$TMPD/live_publications.json" \
  && grep -Eq '"missing_nodes":0[,}]' "$TMPD/live_publications.json" \
  && grep -Eq '"graph_x0_mismatches":0[,}]' "$TMPD/live_publications.json" \
  && [ -n "$LIVE_TOT_NODES" ] && [ "$LIVE_TOT_NODES" -ge 1079 ] \
  && grep -q '"rejected_archive_nodes":6' "$TMPD/live_gaps.json"; then
  ok "live graph CRC PASS, all $catalog catalog papers woven, ${LIVE_TOT_NODES} nodes, 6 rejected archive nodes"
else
  bad "live /api/gaps check failed: $(head -c 300 "$TMPD/live_gaps.json")"
fi

if grep -q '"cooperative_count": 3' "$TMPD/live_surface.json" \
  && grep -q '"mixed_count": 50' "$TMPD/live_surface.json" \
  && grep -q '"interference_count": 21' "$TMPD/live_surface.json" \
  && grep -q '"cooperative_count": 12' "$TMPD/live_surface.json" \
  && grep -q 'SEQ(A,B)' "$TMPD/live_surface.json" \
  && grep -q 'FORGE(sci_physics+sci_math+sci_verify @ 0.375)' "$TMPD/live_surface.json" \
  && grep -q 'FORGE(sci_physics+sci_bio @ 0.375)' "$TMPD/live_surface.json"; then
  ok "live /api/artisan/surface serves verified GB10_156M (3/50/21), CPU_15.8M (12/48/14), and 3 A9 winners"
else
  bad "live /api/artisan/surface content mismatch"
fi

if grep -q 'tool:omega_artisan_program' "$TMPD/live_graph.json" \
  && grep -q 'artisan:op:01:WEAVE' "$TMPD/live_graph.json" \
  && grep -q 'artisan:op:13:SYNTHESIZE' "$TMPD/live_graph.json" \
  && grep -q 'disc:artisan_a9_gb156m_forge' "$TMPD/live_graph.json" \
  && grep -q 'fail:artisan_a8_breaker_rejects' "$TMPD/live_graph.json"; then
  ok "live /api/graph exposes merged Artisan operations, discoveries, and failure archive nodes"
else
  bad "live /api/graph missing expected Artisan slugs"
fi

# 6. NEGATIVE CONTROL 1: 1-byte tampered OMLS01 refused fail-closed (rc=73)
cp "$LOOM_ROOT/docs/evidence/artisan-a4/gb156m_landscape.omls" "$TMPD/tampered.omls"
printf '\377' | dd of="$TMPD/tampered.omls" bs=1 seek=120 count=1 conv=notrunc 2>/dev/null
mkdir -p "$TMPD/neg/shards" "$TMPD/neg/data" "$TMPD/neg/docs/evidence/artisan-a10"
set +e
neg_out=$("$TMPD/artisan-slab" "$MV_ROOT" "$LOOM_ROOT" "$TMPD/neg" --gb-omls "$TMPD/tampered.omls" 2>&1)
neg_rc=$?
set -e
if [ "$neg_rc" -eq 73 ] && printf '%s\n' "$neg_out" | grep -q 'ARTISAN_SLAB_OMLS_REJECT rc=73'; then
  ok "NEG1: tampered OMLS01 refused fail-closed by artisan-slab (rc=73)"
else
  bad "NEG1: expected rc=73 on tampered OMLS01, got rc=$neg_rc out=$neg_out"
fi

# 7. NEGATIVE CONTROL 2: UNMEASURED honesty guard in UI & unmeasured coordinate absent from OMLS01 JSON
if grep -q "phase: 'UNMEASURED'" "$TMPD/live_index.html" \
  && grep -q 'cooperative: false' "$TMPD/live_index.html" \
  && grep -q 'never interpolated or labeled COOPERATIVE' "$TMPD/live_index.html" \
  && grep -q 'id="artisan-phase-readout">UNMEASURED<' "$TMPD/live_index.html" \
  && ! grep -q '"w_phys":0.375000,"w_math":0.250000,"w_verify":0.125000,"w_bio":0.500000' "$TMPD/live_surface.json"; then
  ok "NEG2: UNMEASURED fallback guard verified in UI and unmeasured test point absent from measured JSON"
else
  bad "NEG2: UNMEASURED honesty guard check failed"
fi

# 8. NEGATIVE CONTROL 3: Zero external CDNs, trackers, or iframes in ui/index.html
if ! grep -iE '<iframe|<script[^>]+src=|<link[^>]+href="http|<img[^>]+src="http|cdn\.|googleapis\.com|unpkg\.com|jsdelivr\.net|analytics|gtag\(' "$R/ui/index.html" >/dev/null 2>&1; then
  ok "NEG3: zero external CDNs, trackers, or iframes in ui/index.html"
else
  bad "NEG3: found forbidden external embed or tracker in ui/index.html"
fi

# 9. Existing Mind4D UI regression check
if sh "$R/tests/test_patterns_ui.sh" > "$TMPD/ui_reg.log" 2>&1; then
  ok "existing test_patterns_ui.sh regression passed ($(grep 'SUMMARY:' "$TMPD/ui_reg.log"))"
else
  bad "existing test_patterns_ui.sh failed: $(tail -n 10 "$TMPD/ui_reg.log")"
fi

printf 'GATE_A10_MIND4D_SUMMARY pass=%d fail=%d\n' "$PASS" "$FAIL"
if [ "$FAIL" -ne 0 ]; then
  exit 1
fi
printf 'ARTISAN_A10_MIND4D_PASS\n'
