#!/usr/bin/env sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Pure-POSIX test suite for OM4D01 (om4d_core.om + om4d_cli.om -> build/om4d).
# Zero C, zero gcc, zero Python.

set -eu

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OMC="/home/drakestapleton/omega-mv/seed/out/omc"
INSPECTOR="$HOME/.local/bin/omega-inspector"
BIN="$REPO_ROOT/build/om4d"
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

expect_fail() {
  desc="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    bad "$desc (unexpectedly succeeded)"
  else
    ok "$desc"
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

TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT

mkdir -p "$REPO_ROOT/build"

# 1. Strict omega-inspector scan on source files and combined unit
if timeout 60s "$INSPECTOR" scan --strict "$REPO_ROOT/om/om4d_core.om" --json > "$TMPD/insp_core.json" 2>&1; then
  if grep -q '"verdict":"CLEAN"' "$TMPD/insp_core.json" && grep -q '"reg_over":0' "$TMPD/insp_core.json" && grep -q '"decl_after_fn":0' "$TMPD/insp_core.json"; then
    ok "omega-inspector --strict om/om4d_core.om CLEAN (reg_over=0, decl_after_fn=0)"
  else
    bad "omega-inspector om/om4d_core.om fields: $(cat "$TMPD/insp_core.json")"
  fi
else
  bad "omega-inspector --strict om/om4d_core.om failed"
fi

if timeout 60s "$INSPECTOR" scan --strict "$REPO_ROOT/om/om4d_cli.om" --json > "$TMPD/insp_cli.json" 2>&1; then
  if grep -q '"verdict":"CLEAN"' "$TMPD/insp_cli.json" && grep -q '"reg_over":0' "$TMPD/insp_cli.json" && grep -q '"decl_after_fn":0' "$TMPD/insp_cli.json"; then
    ok "omega-inspector --strict om/om4d_cli.om CLEAN (reg_over=0, decl_after_fn=0)"
  else
    bad "omega-inspector om/om4d_cli.om fields: $(cat "$TMPD/insp_cli.json")"
  fi
else
  bad "omega-inspector --strict om/om4d_cli.om failed"
fi

cat "$REPO_ROOT/om/om4d_core.om" "$REPO_ROOT/om/om4d_cli.om" > "$TMPD/om4d_all.om"
if timeout 60s "$INSPECTOR" scan --strict "$TMPD/om4d_all.om" --json > "$TMPD/insp_all.json" 2>&1; then
  if grep -q '"verdict":"CLEAN"' "$TMPD/insp_all.json" && grep -q '"decl_after_fn":0' "$TMPD/insp_all.json"; then
    ok "omega-inspector --strict combined unit CLEAN (decl_after_fn=0)"
  else
    bad "omega-inspector combined unit fields"
  fi
else
  bad "omega-inspector --strict combined unit failed"
fi

# 2. Compile build/om4d via pinned omc
if timeout 60s "$OMC" < "$TMPD/om4d_all.om" > "$BIN" 2> "$TMPD/omc.err"; then
  chmod +x "$BIN"
  ok "omc compiled build/om4d ($(wc -c < "$BIN") bytes)"
else
  bad "omc compile failed: $(cat "$TMPD/omc.err")"
  exit 1
fi

# 3. init + exact OM4D01 magic bytes + verify + empty export-om
SLAB_EMPTY="$TMPD/empty.om4d"
"$BIN" init "$SLAB_EMPTY" | grep -q "^INIT OK " && ok "init empty slab" || bad "init empty slab"
MAGIC_HEX="$(od -An -tx1 -N 8 "$SLAB_EMPTY" | tr -s ' \t\n' ' ' | sed 's/^ //;s/ $//')"
[ "$MAGIC_HEX" = "4f 4d 34 44 30 31 00 00" ] && ok "exact OM4D01\\0\\0 magic bytes (4f 4d 34 44 30 31 00 00)" || bad "magic bytes mismatch: $MAGIC_HEX"
"$BIN" verify "$SLAB_EMPTY" | grep -q "^VERIFY OK nodes=0 edges=0 str_bytes=0 " && ok "verify empty slab" || bad "verify empty slab"
"$BIN" export-om "$SLAB_EMPTY" "$TMPD/empty_unit.om" | grep -q "^EXPORT_OM OK nodes=0 edges=0 " && ok "export-om empty slab" || bad "export-om empty slab"
timeout 60s "$INSPECTOR" scan --strict "$TMPD/empty_unit.om" --json | grep -q '"verdict":"CLEAN"' && ok "omega-inspector empty exported .om CLEAN" || bad "omega-inspector empty exported .om"
timeout 60s "$OMC" < "$TMPD/empty_unit.om" > "$TMPD/empty_unit" && chmod +x "$TMPD/empty_unit" && "$TMPD/empty_unit" | grep -q "^OM4D01_UNIT PASS nodes=0 edges=0 " && ok "empty exported .om compile + parity PASS" || bad "empty exported .om compile + parity"

# 4. Multi-shard ingest with cross-shard edges, comments, negative coords, and idempotency
cat <<'EOF' > "$TMPD/n1.tsv"
# Shard 1 nodes
slug	kind	title	x_topic	y_mech	z_evid	t_causal	source
idea:root	idea	Foundational 4D Lattice Idea	-800	900	0	10	file:ideas/root.md#L1
note:arch	note	Architecture Blueprint	-200	300	1	20	file:notes/arch.md#L5
repo:core	repo	Pure OM-2 Core Engine	-100	0	2	30	git:omega-mind4d@0000001
EOF

cat <<'EOF' > "$TMPD/e1.tsv"
# Shard 1 edges (including cross-shard target paper:law from shard 2)
src_slug	dst_slug	rel_type	weight_milli	gauge	provenance
idea:root	note:arch	depends-on	950	0	file:notes/arch.md#L10
note:arch	repo:core	depends-on	1000	0	file:notes/arch.md#L20
idea:root	paper:law	supports	850	0	doi:10.5281/zenodo.999999
EOF

cat <<'EOF' > "$TMPD/n2.tsv"
slug	kind	title	x_topic	y_mech	z_evid	t_causal	source
paper:law	paper	Discrete Gauge Holonomy Law	-750	950	3	35	doi:10.5281/zenodo.999999
cortex:xor	cortex-circuit	Layer 11 XOR Interference Locus	300	-200	2	40	log:predict.txt#L12
receipt:v1	receipt	Initial Verification Receipt	100	-400	2	40	file:docs/r1.md#L1
disc:v2	discovery	Decoupled Surgical Recovery	350	-150	3	50	file:DISCOVERY-BOARD.md#L9
EOF

cat <<'EOF' > "$TMPD/e2.tsv"
src_slug	dst_slug	rel_type	weight_milli	gauge	provenance
repo:core	paper:law	contradicts	900	2	file:notes/drift.md#L4
paper:law	cortex:xor	proves	1000	0	doi:10.5281/zenodo.999999
cortex:xor	receipt:v1	interferes-with	800	1	log:predict.txt#L88
receipt:v1	disc:v2	supersedes	1000	1	file:DISCOVERY-BOARD.md#L11
repo:core	disc:v2	supports	900	0	file:DISCOVERY-BOARD.md#L15
EOF

SLAB="$TMPD/graph.om4d"
"$BIN" init "$SLAB" >/dev/null
ING1="$("$BIN" ingest "$SLAB" "$TMPD/n1.tsv" "$TMPD/e1.tsv" "$TMPD/n2.tsv" "$TMPD/e2.tsv")"
printf '%s\n' "$ING1" | grep -q "^INGEST OK nodes=7 added_nodes=7 skipped_nodes=0 edges=8 added_edges=8 skipped_edges=0$" && ok "multi-shard ingest with cross-shard slugs" || bad "multi-shard ingest: $ING1"

SHA1="$(sha256sum "$SLAB" | awk '{print $1}')"
ING2="$("$BIN" ingest "$SLAB" "$TMPD/n1.tsv" "$TMPD/e1.tsv" "$TMPD/n2.tsv" "$TMPD/e2.tsv")"
SHA2="$(sha256sum "$SLAB" | awk '{print $1}')"
if printf '%s\n' "$ING2" | grep -q "added_nodes=0 skipped_nodes=7 edges=8 added_edges=0 skipped_edges=8" && [ "$SHA1" = "$SHA2" ]; then
  ok "idempotent re-ingest preserves exact slab SHA-256 ($SHA1)"
else
  bad "idempotent re-ingest mismatch: $ING2 ($SHA1 vs $SHA2)"
fi

# 5. add-node + add-link (explicit gauge + default gauge + 2-cycle tension + flat double-negation triangle)
"$BIN" add-node "$SLAB" "node:flat_a" idea "Flat A" 10 10 0 60 "file:flat.md#L1" | grep -q "^ADD_NODE OK id=8 " && ok "add-node node:flat_a" || bad "add-node node:flat_a"
"$BIN" add-node "$SLAB" "node:flat_b" idea "Flat B" 20 20 0 70 "file:flat.md#L2" | grep -q "^ADD_NODE OK id=9 " && ok "add-node node:flat_b" || bad "add-node node:flat_b"
"$BIN" add-node "$SLAB" "node:flat_c" idea "Flat C" 30 30 0 80 "file:flat.md#L3" | grep -q "^ADD_NODE OK id=10 " && ok "add-node node:flat_c" || bad "add-node node:flat_c"

# Flat triangle: contradicts(2) + contradicts(2) + supports(0) => holonomy (2+2-0)%4 = 0 (must NOT add a nonzero triangle!)
"$BIN" add-link "$SLAB" "node:flat_a" "node:flat_b" contradicts 900 2 "file:flat.md#L4" >/dev/null
"$BIN" add-link "$SLAB" "node:flat_b" "node:flat_c" contradicts 900 2 "file:flat.md#L5" >/dev/null
"$BIN" add-link "$SLAB" "node:flat_a" "node:flat_c" supports 900 "file:flat.md#L6" >/dev/null

# Add a 2-cycle contradiction on (idea:root, note:arch): depends-on(0) + contradicts(2) => H2 = 2
"$BIN" add-link "$SLAB" "1" "2" contradicts 700 2 "file:tension2.md#L1" | grep -q "^ADD_LINK OK " && ok "add-link by numeric ID + 2-cycle tension" || bad "add-link by numeric ID"

# 6. Verify, stats, find, cone, path, impact, holonomy, export-json
"$BIN" verify "$SLAB" | grep -q "^VERIFY OK nodes=10 edges=12 " && ok "verify 10-node 12-edge slab" || bad "verify 10-node slab"
STATS="$("$BIN" stats "$SLAB")"
printf '%s\n' "$STATS" | grep -q "^STATS nodes=10 edges=12 " && ok "stats summary" || bad "stats: $STATS"

FIND="$("$BIN" find "$SLAB" "HOLONOMY")"
printf '%s\n' "$FIND" | grep -q "^FIND matches=1$" && printf '%s\n' "$FIND" | grep -q "paper:law" && ok "find case-insensitive substring" || bad "find: $FIND"

CONE="$("$BIN" cone "$SLAB" "repo:core")"
printf '%s\n' "$CONE" | grep -q "BACKWARD_CAUSAL count=2" && ok "cone backward causal closure (idea:root, note:arch)" || bad "cone: $CONE"

PATH_OUT="$("$BIN" path "$SLAB" "idea:root" "disc:v2")"
printf '%s\n' "$PATH_OUT" | grep -q "^PATH hops=3$" && ok "path shortest logic chain (3 hops)" || bad "path: $PATH_OUT"

PATH_NONE="$("$BIN" path "$SLAB" "disc:v2" "idea:root")"
printf '%s\n' "$PATH_NONE" | grep -q "^PATH none$" && ok "path unreachable returns PATH none" || bad "path none: $PATH_NONE"

IMP="$("$BIN" impact "$SLAB" "receipt:v1")"
printf '%s\n' "$IMP" | grep -q "active_tip=disc:v2 affected=1 " && ok "impact active_tip + forward causal cascade" || bad "impact: $IMP"

HOL="$("$BIN" holonomy "$SLAB")"
# Expect: nz_c2=1 (root-arch), nz_c3=0 (flat triangle cancelled to 0!), nz_c4>=2 (quads: root-arch-core-law with h=2, and core-law-xor-v1/v2!)
if printf '%s\n' "$HOL" | grep -q "nz_c2=1" && printf '%s\n' "$HOL" | grep -q "nz_c3=0" && printf '%s\n' "$HOL" | grep -q "CYCLE2 h=2" && printf '%s\n' "$HOL" | grep -q "CYCLE4 h="; then
  ok "holonomy detects nonzero 2-cycle & 4-cycles while flat 2+2=0 triangle stays zero"
else
  bad "holonomy unexpected output: $HOL"
fi

# Add a frustrated triangle on flat_a -> flat_b -> flat_c -> flat_a (add contradicts on flat_c -> flat_a => 2+2+2=2 mod 4)
"$BIN" add-link "$SLAB" "node:flat_c" "node:flat_a" contradicts 900 2 "file:flat.md#L7" >/dev/null
HOL2="$("$BIN" holonomy "$SLAB")"
if printf '%s\n' "$HOL2" | grep -q "nz_c2=2" && printf '%s\n' "$HOL2" | grep -q "nz_c3=1" && printf '%s\n' "$HOL2" | grep -q "CYCLE3 h=2"; then
  ok "holonomy detects frustrated 3-way contradiction triangle (nz_c3=1, h=2)"
else
  bad "holonomy frustrated triangle: $HOL2"
fi

"$BIN" export-json "$SLAB" > "$TMPD/graph.json"
grep -q '"slug":"paper:law"' "$TMPD/graph.json" && grep -q '"nz_c3":1' "$TMPD/graph.json" && ok "export-json valid snapshot" || bad "export-json"

# 7. export-om: inspector strict CLEAN + omc compile + bit-exact parity check
EXP_OUT="$("$BIN" export-om "$SLAB" "$TMPD/export_unit.om")"
HOL_LINE="$(printf '%s\n' "$HOL2" | head -n 1)"
EXP_HFNV="$(printf '%s\n' "$HOL_LINE" | sed 's/.*hol_fnv=\([0-9a-f]*\).*/\1/')"
EXP_PFNV="$(printf '%s\n' "$HOL_LINE" | sed 's/.*parity_fnv=\([0-9a-f]*\).*/\1/')"

if timeout 60s "$INSPECTOR" scan --strict "$TMPD/export_unit.om" --json > "$TMPD/insp_exp.json" 2>&1; then
  if grep -q '"verdict":"CLEAN"' "$TMPD/insp_exp.json" && grep -q '"reg_over":0' "$TMPD/insp_exp.json" && grep -q '"decl_after_fn":0' "$TMPD/insp_exp.json"; then
    ok "omega-inspector --strict exported .om unit CLEAN"
  else
    bad "omega-inspector exported .om fields: $(cat "$TMPD/insp_exp.json")"
  fi
else
  bad "omega-inspector exported .om failed"
fi

if timeout 60s "$OMC" < "$TMPD/export_unit.om" > "$TMPD/export_unit" 2> "$TMPD/exp_omc.err"; then
  chmod +x "$TMPD/export_unit"
  UNIT_OUT="$("$TMPD/export_unit")"
  if printf '%s\n' "$UNIT_OUT" | grep -q "OM4D01_UNIT PASS nodes=10 edges=13 " && printf '%s\n' "$UNIT_OUT" | grep -q "hol_fnv=$EXP_HFNV parity_fnv=$EXP_PFNV"; then
    ok "export-om compiled & bit-exact parity PASS (hol_fnv=$EXP_HFNV parity_fnv=$EXP_PFNV)"
  else
    bad "export-om parity mismatch: $UNIT_OUT vs $HOL_LINE"
  fi
else
  bad "export-om omc compile failed: $(cat "$TMPD/exp_omc.err")"
fi

# 8. Negative Controls (all MUST fail closed!)
# NC1..NC4: 1-bit CRC-32C tamper in header, node record, edge record, string pool
flip_bit "$SLAB" "$TMPD/tamper_hdr.om4d" 16
expect_fail "NC1: 1-bit flip in header refused by CRC-32C" "$BIN" verify "$TMPD/tamper_hdr.om4d"

flip_bit "$SLAB" "$TMPD/tamper_node.om4d" 72
expect_fail "NC2: 1-bit flip in node record refused by CRC-32C" "$BIN" verify "$TMPD/tamper_node.om4d"

# edges start at 64 + 10*64 = 704
flip_bit "$SLAB" "$TMPD/tamper_edge.om4d" 712
expect_fail "NC3: 1-bit flip in edge record refused by CRC-32C" "$BIN" verify "$TMPD/tamper_edge.om4d"

# string pool starts at 64 + 10*64 + 13*48 = 1328
flip_bit "$SLAB" "$TMPD/tamper_str.om4d" 1330
expect_fail "NC4: 1-bit flip in string pool refused by payload CRC-32C" "$BIN" verify "$TMPD/tamper_str.om4d"

# NC5: trailing garbage byte
cp "$SLAB" "$TMPD/tamper_trunc.om4d"
printf 'X' >> "$TMPD/tamper_trunc.om4d"
expect_fail "NC5: trailing byte refused by exact slab framing" "$BIN" verify "$TMPD/tamper_trunc.om4d"

# NC6: backward-time depends-on (t_dst < t_src)
BEFORE_SHA="$(sha256sum "$SLAB" | awk '{print $1}')"
expect_fail "NC6: backward-time depends-on (t=30 -> t=10) refused fail-closed" "$BIN" add-link "$SLAB" "repo:core" "idea:root" depends-on 900 0 "file:bad.md#L1"

# NC7: equal-time depends-on (t_dst == t_src: cortex:xor t=40, receipt:v1 t=40)
expect_fail "NC7: equal-time depends-on (t=40 -> t=40) refused fail-closed" "$BIN" add-link "$SLAB" "cortex:xor" "receipt:v1" depends-on 900 0 "file:bad.md#L2"

# NC8: backward-time supersedes
expect_fail "NC8: backward-time supersedes refused fail-closed" "$BIN" add-link "$SLAB" "disc:v2" "receipt:v1" supersedes 900 1 "file:bad.md#L3"

# NC9: duplicate supersedes outdegree (receipt:v1 already supersedes -> disc:v2)
expect_fail "NC9: forked supersedes outdegree>1 refused fail-closed" "$BIN" add-link "$SLAB" "receipt:v1" "node:flat_a" supersedes 900 1 "file:bad.md#L4"

# NC10: superluminal spatial cone jump (|dx|=20000 > 8192 * dt=1)
"$BIN" add-node "$SLAB" "node:far" idea "Far Node" 20000 0 0 81 "file:far.md#L1" >/dev/null
expect_fail "NC10: superluminal lightcone jump (d3 > 8192*dt) refused fail-closed" "$BIN" add-link "$SLAB" "node:flat_c" "node:far" depends-on 900 0 "file:far.md#L2"

# NC11: same-epoch causal cycle (cortex:xor t=40 -> receipt:v1 t=40 already exists; adding receipt:v1 -> cortex:xor proves creates causal 2-cycle!)
expect_fail "NC11: same-epoch causal cycle refused fail-closed" "$BIN" add-link "$SLAB" "receipt:v1" "cortex:xor" proves 900 0 "file:cycle.md#L1"

# NC12: self-loop
expect_fail "NC12: self-loop refused fail-closed" "$BIN" add-link "$SLAB" "idea:root" "idea:root" supports 900 0 "file:self.md#L1"

# NC13: tampered exported .om unit detects mismatch at runtime
sed 's/put ge_g 1 0/put ge_g 1 3/' "$TMPD/export_unit.om" > "$TMPD/tamper_unit.om"
timeout 60s "$OMC" < "$TMPD/tamper_unit.om" > "$TMPD/tamper_unit" && chmod +x "$TMPD/tamper_unit"
expect_fail "NC13: tampered exported .om unit fails parity self-check" "$TMPD/tamper_unit"

# NC14: malformed TSV header refused without corrupting slab
printf 'bad\theader\n' > "$TMPD/bad_n.tsv"
printf 'src_slug\tdst_slug\trel_type\tweight_milli\tgauge\tprovenance\n' > "$TMPD/empty_e.tsv"
SHA_PRE="$(sha256sum "$SLAB" | awk '{print $1}')"
expect_fail "NC14: malformed TSV header refused fail-closed" "$BIN" ingest "$SLAB" "$TMPD/bad_n.tsv" "$TMPD/empty_e.tsv"
SHA_POST="$(sha256sum "$SLAB" | awk '{print $1}')"
[ "$SHA_PRE" = "$SHA_POST" ] && ok "slab unchanged after failed ingest" || bad "slab mutated on failed ingest"

printf '\nSUMMARY: pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
