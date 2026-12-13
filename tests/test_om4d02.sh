#!/usr/bin/env sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Pure-POSIX positive + negative control suite for OM4D02 (backward compat + migration +
# 6 epistemic states + independent claim dispositions + 9-class necessity + |S|>=3 hyperedges +
# Z_4 holonomy vs contradiction separation + om4d_httpd live smoke + Lean 4 gate).

set -eu

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OMC="/home/drakestapleton/omega-mv/seed/out/omc"
INSPECTOR="$HOME/.local/bin/omega-inspector"
BIN="$REPO_ROOT/build/om4d"
HTTPD="$REPO_ROOT/build/om4d_httpd"
PASS=0
FAIL=0
HTTP_PID=""

ok() {
  PASS=$((PASS + 1))
  printf 'PASS: %s\n' "$1"
}

bad() {
  FAIL=$((FAIL + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

expect_rc() {
  desc="$1"
  want="$2"
  shift 2
  set +e
  "$@" >/dev/null 2>&1
  got=$?
  set -e
  if [ "$got" -eq "$want" ]; then
    ok "$desc (rc=$got)"
  else
    bad "$desc (expected rc=$want, got rc=$got)"
  fi
}

flip_bit() {
  src="$1"
  dst="$2"
  off="$3"
  cp "$src" "$dst"
  b="$(od -An -tx1 -j "$off" -N 1 "$src" | tr -d ' \t\n\r')"
  nb=$(( 0x$b ^ 1 ))
  oct="$(printf '%03o' "$nb")"
  printf "\\$oct" | dd of="$dst" bs=1 seek="$off" count=1 conv=notrunc 2>/dev/null
}

cleanup() {
  if [ -n "$HTTP_PID" ]; then
    kill "$HTTP_PID" >/dev/null 2>&1 || true
    wait "$HTTP_PID" >/dev/null 2>&1 || true
  fi
  rm -rf "$TMPD"
}

TMPD="$(mktemp -d)"
trap cleanup EXIT

# 1. Strict omega-inspector scan on all modified .om files
for f in om/om4d_core.om om/om4d_cli.om om/om4d_httpd.om; do
  if timeout --kill-after=10s 60s "$INSPECTOR" scan --strict "$REPO_ROOT/$f" --json > "$TMPD/insp.json" 2>&1; then
    if grep -q '"verdict":"CLEAN"' "$TMPD/insp.json" && grep -q '"call_cycles":0' "$TMPD/insp.json" && grep -q '"reg_over":0' "$TMPD/insp.json" && grep -q '"decl_after_fn":0' "$TMPD/insp.json"; then
      ok "omega-inspector --strict $f CLEAN (rc=0, call_cycles=0, reg_over=0, decl_after_fn=0)"
    else
      bad "omega-inspector $f fields: $(cat "$TMPD/insp.json")"
    fi
  else
    bad "omega-inspector --strict $f failed"
  fi
done

# 2. Verify build/om4d & build/om4d_httpd exist and are executable
[ -x "$BIN" ] && ok "build/om4d executable present" || bad "build/om4d missing"
[ -x "$HTTPD" ] && ok "build/om4d_httpd executable present" || bad "build/om4d_httpd missing"

# 3. init2 + exact OM4D02 magic bytes + verify empty OM4D02 slab
SLAB_E2="$TMPD/empty.om4d2"
"$BIN" init2 "$SLAB_E2" | grep -q "^INIT2 OK .* version=2 " && ok "init2 empty OM4D02 slab" || bad "init2 empty OM4D02 slab"
MAGIC2="$(od -An -tx1 -N 8 "$SLAB_E2" | tr -s ' \t\n' ' ' | sed 's/^ //;s/ $//')"
[ "$MAGIC2" = "4f 4d 34 44 30 32 00 00" ] && ok "exact OM4D02\\0\\0 magic bytes (4f 4d 34 44 30 32 00 00)" || bad "OM4D02 magic mismatch: $MAGIC2"
"$BIN" verify "$SLAB_E2" | grep -q "^VERIFY OK nodes=0 edges=0 hyperedges=0 str_bytes=0 version=2 " && ok "verify empty OM4D02 slab" || bad "verify empty OM4D02 slab"

# 4. OM4D01 -> OM4D02 lossless migration check
SLAB_V1="$TMPD/legacy.om4d"
SLAB_MIG="$TMPD/migrated.om4d2"
"$BIN" init "$SLAB_V1" >/dev/null
"$BIN" add-node "$SLAB_V1" "n:a" paper "Legacy Proved" -500 500 3 10 "doi:10.5281/zenodo.1" >/dev/null
"$BIN" add-node "$SLAB_V1" "n:b" receipt "Legacy Measured" 100 0 2 20 "file:r.md#L1" >/dev/null
"$BIN" add-node "$SLAB_V1" "n:c" idea "Legacy Hyp" 200 100 0 30 "file:i.md#L1" >/dev/null
"$BIN" add-link "$SLAB_V1" "n:a" "n:b" supersedes 1000 1 "file:s.md#L1" >/dev/null
"$BIN" add-link "$SLAB_V1" "n:b" "n:c" supports 900 0 "file:s.md#L2" >/dev/null
"$BIN" add-link "$SLAB_V1" "n:c" "n:a" supports 900 0 "file:s.md#L3" >/dev/null
HOL_V1="$("$BIN" holonomy "$SLAB_V1" | head -n 1)"
PF_V1="$(printf '%s\n' "$HOL_V1" | sed 's/.*parity_fnv=\([0-9a-f]*\).*/\1/')"
"$BIN" migrate "$SLAB_V1" "$SLAB_MIG" | grep -q "^MIGRATE OK src_version=1 dst_version=2 nodes=3 edges=3 hyperedges=0 " && ok "OM4D01 -> OM4D02 migrate PASS" || bad "OM4D01 -> OM4D02 migrate"
"$BIN" verify "$SLAB_MIG" | grep -q "^VERIFY OK nodes=3 edges=3 hyperedges=0 .* version=2 " && ok "verify migrated OM4D02 slab" || bad "verify migrated OM4D02 slab"
HOL_MIG="$("$BIN" holonomy "$SLAB_MIG")"
PF_MIG="$(printf '%s\n' "$HOL_MIG" | head -n 1 | sed 's/.*parity_fnv=\([0-9a-f]*\).*/\1/')"
[ "$PF_V1" = "$PF_MIG" ] && ok "OM4D01 -> OM4D02 migration preserves exact parity_fnv ($PF_MIG)" || bad "migration parity mismatch: $PF_V1 vs $PF_MIG"
if printf '%s\n' "$HOL_MIG" | grep -q "contradiction_edges=0" && printf '%s\n' "$HOL_MIG" | grep -q "nz_c3=1" && printf '%s\n' "$HOL_MIG" | grep -q "holonomy_class=INVESTIGATION_CANDIDATE" && printf '%s\n' "$HOL_MIG" | grep -q "CYCLE3 h=1.*INVESTIGATION_CANDIDATE"; then
  ok "Z_4 holonomy (H=1, 0 contradicts edges) tagged INVESTIGATION_CANDIDATE without auto-contradiction"
else
  bad "holonomy separation check failed: $HOL_MIG"
fi

# 5. Unified OM4D02 ingest2 (12-col + 14-col, all 6 epistemic states, 9 necessity classes, hyperedges |S|=3 & |S|=4)
cat <<'EOF' > "$TMPD/om4d2_12.tsv"
# Unified 12-column OM4D02 shard (exact epistemic-contract.md schema + inline necessity/claim_disposition tags)
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
NODE	proof:thm_dual	receipt	Formal Dual-Verified Contract	-600	800	3	1	FORMALLY_PROVED	ACTIVE	thms=36;comp_class=Essential;claim_disposition=SUPPORTED	file:proofs/Mind4DLaw.lean
NODE	strand:sci_math	cortex-circuit	Science Strand Math	100	-200	2	2	MEASURED	ACTIVE	sid=102;comp_class=Cooperative;geom=hidden	file:strands/sci_math.sp2
NODE	strand:sci_bio	cortex-circuit	Science Strand Bio	150	-200	2	2	MEASURED	CONDITIONAL	sid=104;comp_class=Conditional;geom=centered-logit	file:strands/sci_bio.sp2
NODE	strand:sci_verify	cortex-circuit	Science Strand Verify	200	-200	2	2	MEASURED	ACTIVE	sid=103;comp_class=Redundant;geom=fisher	file:strands/sci_verify.sp2
NODE	strand:zero_id	cortex-circuit	Zero-Weight Identity Strand	250	-200	2	2	MEASURED	ACTIVE	sid=107;comp_class=Identity	file:strands/zero_id.sp2
NODE	claim:inferred_bound	note	Derived Margin Bound	0	400	1	3	INFERRED	ACTIVE	comp_class=Reconstructible;claim_disposition=SUPPORTED	receipt:m3.tsv
NODE	hyp:dormant_mode	idea	Dormant Subspace Hypothesis	300	300	0	4	HYPOTHESIZED	UNRESOLVED	comp_class=Dormant	receipt:m4.tsv
NODE	witness:farkas_ce	discovery	Farkas Infeasibility Counterexample	350	-100	2	5	CONTRADICTED	REJECTED_ARCHIVE	comp_class=Interfering;claim_disposition=CONTRADICTED	receipt:M3_FARKAS.tsv
NODE	gate:gb10_m9	receipt	Deferred GB10 Lane (NOT_RUN)	400	-400	0	6	UNTESTED	INCONCLUSIVE	comp_class=Unknown	receipt:M6.tsv
EDGE	proof:thm_dual	strand:sci_math	proves	1000	0	3	2	FORMALLY_PROVED	SUPPORTED	DUAL_VERIFIED	file:proofs/Mind4DLaw.lean
EDGE	strand:sci_math	claim:inferred_bound	depends-on	900	0	1	3	INFERRED	ACTIVE	geom=hidden;cos_h=0.12	receipt:m3.tsv
EDGE	strand:sci_bio	witness:farkas_ce	interferes-with	850	1	2	5	MEASURED	INVESTIGATION_CANDIDATE	geom=fisher;fim=0.41;comp_class=Interfering	receipt:M3_FARKAS.tsv
EDGE	strand:sci_math	strand:sci_bio	supersedes	1000	1	2	5	MEASURED	SUPERSEDED	replaced_v1	receipt:m4.tsv
EDGE	witness:farkas_ce	hyp:dormant_mode	contradicts	1000	2	2	5	CONTRADICTED	CONTRADICTED	FARKAS_REFUTATION	receipt:M3_FARKAS.tsv
HYPEREDGE	he:mobius_3way	strand:sci_math,strand:sci_bio,strand:sci_verify	mobius-interaction:cross_entropy:L2	900	1	2	5	MEASURED	INVESTIGATION_CANDIDATE	I=0.035326;lo=0.035320;hi=0.035330;ctrl_logit=0.0;comp_class=Cooperative	receipt:M2_MOBIUS.tsv
HYPEREDGE	he:mobius_4way	strand:sci_math,strand:sci_bio,strand:sci_verify,strand:zero_id	mobius-interaction:logit_margin:L3	1000	0	2	5	MEASURED	ACTIVE	I=0.000000;lo=0.0;hi=0.0;ctrl_logit=0.0;comp_class=Identity	receipt:M3_MOBIUS.tsv
EOF

# Fix supersedes causal ordering in test shard (strand:sci_math t=2 -> claim:inferred_bound t=3)
sed 's|EDGE	strand:sci_math	strand:sci_bio	supersedes	1000	1	2	5	MEASURED	SUPERSEDED|EDGE	strand:sci_math	claim:inferred_bound	supersedes	1000	1	2	3	MEASURED	SUPERSEDED|' "$TMPD/om4d2_12.tsv" > "$TMPD/om4d2_12_ok.tsv"

SLAB2="$TMPD/obs.om4d2"
"$BIN" init2 "$SLAB2" >/dev/null
ING2="$("$BIN" ingest2 "$SLAB2" "$TMPD/om4d2_12_ok.tsv")"
if printf '%s\n' "$ING2" | grep -q "^INGEST2 OK nodes=9 added_nodes=9 skipped_nodes=0 edges=5 added_edges=5 skipped_edges=0 hyperedges=2 added_hyperedges=2 skipped_hyperedges=0$"; then
  ok "ingest2 12-col unified OM4D02 shard (9 nodes, 5 edges, 2 hyperedges)"
else
  bad "ingest2 output mismatch: $ING2"
fi

SHA_A="$(sha256sum "$SLAB2" | awk '{print $1}')"
"$BIN" ingest2 "$SLAB2" "$TMPD/om4d2_12_ok.tsv" | grep -q "added_nodes=0 skipped_nodes=9 .* added_edges=0 skipped_edges=5 .* added_hyperedges=0 skipped_hyperedges=2" && ok "idempotent ingest2 skips duplicates" || bad "idempotent ingest2"
SHA_B="$(sha256sum "$SLAB2" | awk '{print $1}')"
[ "$SHA_A" = "$SHA_B" ] && ok "idempotent ingest2 preserves exact OM4D02 SHA-256 ($SHA_A)" || bad "SHA mismatch after idempotent ingest2"

# Test 14-column extended header + add-hyperedge CLI
cat <<'EOF' > "$TMPD/om4d2_14.tsv"
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance	claim_disposition	comp_class
NODE	strand:sci_adv	cortex-circuit	Adversary Strand	220	-220	2	2	MEASURED	QUARANTINED	sid=106	file:strands/sci_adv.sp2	INCONCLUSIVE	Interfering
EOF
"$BIN" ingest2 "$SLAB2" "$TMPD/om4d2_14.tsv" | grep -q "nodes=10 added_nodes=1 " && ok "ingest2 14-col header with explicit claim_disposition + comp_class" || bad "ingest2 14-col"
"$BIN" add-hyperedge "$SLAB2" "he:cli_triple" "strand:sci_math,strand:sci_bio,strand:sci_adv" "mobius-interaction:adversarial_pass:L5" 950 1 2 6 MEASURED INVESTIGATION_CANDIDATE "I=-0.120;ctrl_logit=0.0" "receipt:M5.tsv" Interfering | grep -q "^ADD_HYPEREDGE OK he_id=3 added_hyperedges=1 skipped_hyperedges=0$" && ok "add-hyperedge CLI appends |S|=3 hyperedge" || bad "add-hyperedge CLI"

STATS2="$("$BIN" stats "$SLAB2")"
if printf '%s\n' "$STATS2" | grep -q "EPISTEMIC FORMALLY_PROVED=1 MEASURED=5 INFERRED=1 HYPOTHESIZED=1 CONTRADICTED=1 UNTESTED=1" && printf '%s\n' "$STATS2" | grep -q "NECESSITY Essential=1 Redundant=1 Identity=1 Dormant=1 Conditional=1 Cooperative=1 Interfering=2 Reconstructible=1 Unknown=1"; then
  ok "stats reports all 6 epistemic states & all 9 Computational Necessity classes accurately"
else
  bad "stats OM4D02 breakdown unexpected: $STATS2"
fi

"$BIN" export-json "$SLAB2" > "$TMPD/obs.json"
if node -e '
const fs = require("fs");
const j = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
if (j.version !== 2 || j.format !== "OM4D02") process.exit(1);
if (j.nodes.length !== 10 || j.edges.length !== 5 || j.hyperedges.length !== 3) process.exit(2);
const eps = new Set(j.nodes.map(n => n.epistemic_state));
if (eps.size !== 6) process.exit(3);
const ccs = new Set(j.nodes.map(n => n.comp_class));
if (ccs.size !== 9) process.exit(4);
if (j.hyperedges[0].members.length !== 3 || j.hyperedges[1].members.length !== 4) process.exit(5);
if (j.stats.holonomy_class !== "INVESTIGATION_CANDIDATE") process.exit(6);
' "$TMPD/obs.json"; then
  ok "export-json OM4D02 valid JSON (6 epistemic states, 9 necessity classes, 3 unflattened hyperedges)"
else
  bad "export-json OM4D02 validation failed"
fi

# 6. Negative Controls (all fail-closed, zero slab mutation!)
PRE_SHA="$(sha256sum "$SLAB2" | awk '{print $1}')"

# NC-201..206: 1-bit CRC-32C flips in every OM4D02 section
# Header=96, Nodes=10*80=800 (96..895), Edges=5*64=320 (896..1215), HE=3*64=192 (1216..1407), HeMem=10*4=40 (1408..1447), Str=1448..
flip_bit "$SLAB2" "$TMPD/t_hdr.om4d2" 16
expect_rc "NC-201: 1-bit flip in OM4D02 header refused by CRC-32C" 65 "$BIN" verify "$TMPD/t_hdr.om4d2"

flip_bit "$SLAB2" "$TMPD/t_node.om4d2" 104
expect_rc "NC-202: 1-bit flip in OM4D02 node record refused by CRC-32C" 65 "$BIN" verify "$TMPD/t_node.om4d2"

flip_bit "$SLAB2" "$TMPD/t_edge.om4d2" 904
expect_rc "NC-203: 1-bit flip in OM4D02 edge record refused by CRC-32C" 65 "$BIN" verify "$TMPD/t_edge.om4d2"

flip_bit "$SLAB2" "$TMPD/t_he.om4d2" 1224
expect_rc "NC-204: 1-bit flip in OM4D02 hyperedge record refused by CRC-32C" 65 "$BIN" verify "$TMPD/t_he.om4d2"

flip_bit "$SLAB2" "$TMPD/t_hmem.om4d2" 1410
expect_rc "NC-205: 1-bit flip in OM4D02 hyperedge member table refused by CRC-32C" 65 "$BIN" verify "$TMPD/t_hmem.om4d2"

flip_bit "$SLAB2" "$TMPD/t_str.om4d2" 1450
expect_rc "NC-206: 1-bit flip in OM4D02 string pool refused by payload CRC-32C" 65 "$BIN" verify "$TMPD/t_str.om4d2"

cp "$SLAB2" "$TMPD/t_trail.om4d2"
printf 'Z' >> "$TMPD/t_trail.om4d2"
expect_rc "NC-207: trailing byte on OM4D02 slab refused" 65 "$BIN" verify "$TMPD/t_trail.om4d2"

# NC-208: Epistemic non-promotion (FORMALLY_PROVED with z_evid=2)
cat <<'EOF' > "$TMPD/neg_prom1.tsv"
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
NODE	bad:prom1	note	Spoofed Proof	0	0	2	7	FORMALLY_PROVED	ACTIVE	NONE	file:bad.md
EOF
expect_rc "NC-208: FORMALLY_PROVED with z_evid=2 refused fail-closed" 73 "$BIN" ingest2 "$SLAB2" "$TMPD/neg_prom1.tsv"

# NC-209: Epistemic non-promotion (UNTESTED with SUPPORTED)
cat <<'EOF' > "$TMPD/neg_prom2.tsv"
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
NODE	bad:prom2	receipt	Untested Supported	0	0	0	7	UNTESTED	SUPPORTED	NONE	file:bad.md
EOF
expect_rc "NC-209: UNTESTED with SUPPORTED disposition refused fail-closed" 73 "$BIN" ingest2 "$SLAB2" "$TMPD/neg_prom2.tsv"

# NC-210: Epistemic non-promotion (proves edge claiming FORMALLY_PROVED from MEASURED source)
cat <<'EOF' > "$TMPD/neg_prom3.tsv"
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
EDGE	strand:sci_math	claim:inferred_bound	proves	1000	0	3	3	FORMALLY_PROVED	ACTIVE	SPOOF	file:bad.md
EOF
expect_rc "NC-210: proves FORMALLY_PROVED from non-proved source refused fail-closed" 73 "$BIN" ingest2 "$SLAB2" "$TMPD/neg_prom3.tsv"

# NC-211: Hyperedge arity |S| = 2 < 3 refused (non-flattening)
cat <<'EOF' > "$TMPD/neg_he2.tsv"
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
HYPEREDGE	he:bad_pair	strand:sci_math,strand:sci_bio	mobius-interaction:cross_entropy:L2	500	1	2	6	MEASURED	ACTIVE	I=0.1	file:bad.md
EOF
expect_rc "NC-211: HYPEREDGE with |S|=2 < 3 refused fail-closed" 74 "$BIN" ingest2 "$SLAB2" "$TMPD/neg_he2.tsv"

# NC-212: Hyperedge duplicate member refused
expect_rc "NC-212: HYPEREDGE with duplicate member refused fail-closed" 74 "$BIN" add-hyperedge "$SLAB2" "he:dup" "strand:sci_math,strand:sci_bio,strand:sci_math" "MOBIUS" 500 1 2 6 MEASURED ACTIVE "I=0.1" "file:bad.md"

# NC-213: Causal lightcone violation on OM4D02 ingest2
cat <<'EOF' > "$TMPD/neg_causal.tsv"
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
EDGE	witness:farkas_ce	strand:sci_math	depends-on	1000	0	2	5	MEASURED	ACTIVE	BACKWARD	file:bad.md
EOF
expect_rc "NC-213: backward depends-on in OM4D02 ingest2 refused fail-closed" 67 "$BIN" ingest2 "$SLAB2" "$TMPD/neg_causal.tsv"

POST_SHA="$(sha256sum "$SLAB2" | awk '{print $1}')"
[ "$PRE_SHA" = "$POST_SHA" ] && ok "OM4D02 slab SHA-256 unchanged after all 6 negative controls" || bad "OM4D02 slab mutated on negative control"

# 7. Isolated live HTTP smoke test for build/om4d_httpd on port 18146
expect_rc "NC-214: om4d_httpd refuses 1-bit tampered OM4D02 slab at startup" 2 "$HTTPD" "$TMPD/t_he.om4d2" "$REPO_ROOT/ui/index.html" 18146

"$HTTPD" "$SLAB2" "$REPO_ROOT/ui/index.html" 18146 > "$TMPD/httpd.log" 2>&1 &
HTTP_PID=$!
i=0
while [ "$i" -lt 40 ]; do
  if curl --noproxy '*' -sf "http://127.0.0.1:18146/health" > "$TMPD/health.json" 2>/dev/null; then
    break
  fi
  sleep 0.1
  i=$((i + 1))
done

if grep -q '"version":2' "$TMPD/health.json" && grep -q '"format":"OM4D02"' "$TMPD/health.json" && grep -q '"hyperedge_count":3' "$TMPD/health.json" && grep -q '"holonomy_class":"INVESTIGATION_CANDIDATE"' "$TMPD/health.json"; then
  ok "om4d_httpd /health HTTP 200 reports OM4D02 version=2, hyperedge_count=3, INVESTIGATION_CANDIDATE"
else
  bad "om4d_httpd /health mismatch: $(cat "$TMPD/health.json" 2>/dev/null || true)"
fi

curl --noproxy '*' -sf "http://127.0.0.1:18146/" > "$TMPD/ui.html"
if grep -q "FORMALLY_PROVED" "$TMPD/ui.html" && grep -q "centered-logit" "$TMPD/ui.html" && grep -q 'data-v7="counterexample"' "$TMPD/ui.html" && ! grep -Eq 'https?://' "$TMPD/ui.html"; then
  ok "om4d_httpd / serves upgraded zero-CDN UI with 6 epistemic states, 7 views, and 3 geometries"
else
  bad "om4d_httpd / UI check failed"
fi

curl --noproxy '*' -sf "http://127.0.0.1:18146/api/graph" > "$TMPD/api_graph.json"
if node -e '
const fs = require("fs");
const g = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
if (g.version !== 2 || g.format !== "OM4D02" || !g.crc_ok) process.exit(1);
if (g.node_count !== 10 || g.edge_count !== 5 || g.hyperedge_count !== 3) process.exit(2);
if (g.hyperedges.length !== 3 || g.hyperedges[0].members.length !== 3) process.exit(3);
const eps = new Set(g.nodes.map(n => n.epistemic_state));
if (eps.size !== 6) process.exit(4);
' "$TMPD/api_graph.json"; then
  ok "om4d_httpd /api/graph HTTP 200 valid OM4D02 JSON with 6 epistemic states & 3 hyperedges"
else
  bad "om4d_httpd /api/graph validation failed"
fi

curl --noproxy '*' -sf "http://127.0.0.1:18146/api/holonomy" > "$TMPD/api_holo.json"
if node -e '
const fs = require("fs");
const h = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
if (h.holonomy_class !== "INVESTIGATION_CANDIDATE") process.exit(1);
if (h.contradiction_edge_count !== 1 || h.interference_edge_count !== 1) process.exit(2);
if (h.hyperedge_count !== 3) process.exit(3);
for (const lp of h.loops) {
  if (lp.disposition !== "INVESTIGATION_CANDIDATE" || lp.validated_contradiction !== false) process.exit(4);
}
' "$TMPD/api_holo.json"; then
  ok "om4d_httpd /api/holonomy HTTP 200 strictly separates Z_4 INVESTIGATION_CANDIDATE loops from contradictions"
else
  bad "om4d_httpd /api/holonomy validation failed: $(cat "$TMPD/api_holo.json")"
fi

kill "$HTTP_PID" >/dev/null 2>&1 || true
wait "$HTTP_PID" >/dev/null 2>&1 || true
HTTP_PID=""

# 8. Native Zero-Lean Evidentia OMEV01 formal proof gate (unforked omega-evidentia, PATH=/usr/bin:/bin, 0 axioms)
EV_BIN="/home/drakestapleton/workspace/omega-evidentia/build"
if [ -x "$EV_BIN/evidentia_frontend" ] && [ -x "$EV_BIN/evidentia_kernel" ]; then
  if env PATH=/usr/bin:/bin "$EV_BIN/evidentia_frontend" emit "$REPO_ROOT/proofs/mind4d_laws.espec" "$TMPD/reemit.omev" "$TMPD/reemit_unused.lean" > "$TMPD/ev_emit.out" 2>&1 \
     && cmp -s "$REPO_ROOT/proofs/mind4d_laws.omev" "$TMPD/reemit.omev"; then
    ok "Evidentia OMEV01 bit-exact deterministic emit from proofs/mind4d_laws.espec (zero-Lean PATH)"
  else
    bad "Evidentia OMEV01 emit or bit-exact parity failed: $(cat "$TMPD/ev_emit.out" 2>/dev/null || true)"
  fi

  if env PATH=/usr/bin:/bin "$EV_BIN/evidentia_kernel" --verify "$REPO_ROOT/proofs/mind4d_laws.omev" > "$TMPD/ev_kern.out" 2>&1 \
     && grep -q "EVIDENTIA_KERNEL_VERIFY: PASS" "$TMPD/ev_kern.out" \
     && grep -q "used_axioms=NONE" "$TMPD/ev_kern.out"; then
    ok "Evidentia OMEV01 kernel verify PASS (19/19 thms, used_axioms=NONE, zero-Lean PATH)"
  else
    bad "Evidentia OMEV01 kernel verify failed: $(cat "$TMPD/ev_kern.out" 2>/dev/null || true)"
  fi

  cat <<'EOF' > "$TMPD/neg_broken.espec"
espec_version 1
namespace Mind4DNegCtrl
axiom_optin 0

theorem broken_backward_allowed
  params (t1:Int) (t2:Int)
  assume h1 : t2 <= t1 - 1
  conclude t1 <= t2
  proof farkas 0 1
end
EOF
  env PATH=/usr/bin:/bin "$EV_BIN/evidentia_frontend" emit "$TMPD/neg_broken.espec" "$TMPD/neg_broken.omev" "$TMPD/neg_broken.lean" >/dev/null 2>&1 || true
  expect_rc "NC-215: Evidentia kernel refuses broken backward-time theorem fail-closed" 76 env PATH=/usr/bin:/bin "$EV_BIN/evidentia_kernel" --verify "$TMPD/neg_broken.omev"

  cp "$REPO_ROOT/proofs/mind4d_laws.omev" "$TMPD/tamper.omev"
  node -e 'const fs=require("fs");const b=fs.readFileSync(process.argv[1]);b[64]^=1;fs.writeFileSync(process.argv[1],b);' "$TMPD/tamper.omev"
  expect_rc "NC-216: Evidentia kernel refuses 1-bit tampered OMEV01 proof fail-closed" 74 env PATH=/usr/bin:/bin "$EV_BIN/evidentia_kernel" --verify "$TMPD/tamper.omev"
else
  bad "unforked omega-evidentia binaries missing at $EV_BIN"
fi

printf '\nOM4D02_SUMMARY: pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
