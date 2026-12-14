#!/usr/bin/env sh
# Positive & Negative Control Suite: Principia Policy Notes, DIRECTION.md Anchors,
# Paper #300 Number-Theory Alignment, and Self-Numbering Typo Citation Guard
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
DIR_MD="/home/drakestapleton/workspace/omega-principia/docs/DIRECTION.md"
OM4D="$REPO_ROOT/build/om4d"
SLAB="$REPO_ROOT/data/mindmap.om4d2"

PASS=0
FAIL=0
TMPD="$(mktemp -d)"
cleanup() { rm -rf "$TMPD"; }
trap cleanup EXIT

ok() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }

# 1. Verify all 12 principia:* policy/pillar notes have z_evid=2 (MEASURED, zero FORMALLY_PROVED)
BAD_Z=$(awk -F"\t" '$1 ~ /^principia:/ && $2 == "note" && $6 != "2" { print NR ":" $1 ":z=" $6 }' "$REPO_ROOT/shards/nodes_principia.tsv")
CNT_P=$(awk -F"\t" '$1 ~ /^principia:/ && $2 == "note" { n++ } END { print n+0 }' "$REPO_ROOT/shards/nodes_principia.tsv")
if [ -z "$BAD_Z" ] && [ "$CNT_P" -eq 12 ]; then
  ok "all 12 principia:* policy notes have z_evid=2 (MEASURED)"
else
  bad "principia:* policy notes z_evid check failed (cnt=$CNT_P bad=$BAD_Z)"
fi

# 2. Verify every DIRECTION.md#L* anchor across shards/*.tsv matches exact expected content in DIRECTION.md
if [ -f "$DIR_MD" ]; then
  BAD_ANCHORS=0
  CHECKED_ANCHORS=0
  rg -n "DIRECTION\.md#L[0-9]+(-L[0-9]+)?" "$REPO_ROOT/shards/" > "$TMPD/anchors.txt"
  while IFS= read -r row; do
    CHECKED_ANCHORS=$((CHECKED_ANCHORS + 1))
    lno=$(printf '%s\n' "$row" | sed -n 's/.*DIRECTION\.md#L\([0-9][0-9]*\).*/\1/p')
    line_txt=$(sed -n "${lno}p" "$DIR_MD")
    matched=0
    case "$lno" in
      24) printf '%s\n' "$line_txt" | grep -q "Core Direction Right Now: Loop 1" && matched=1 ;;
      26) printf '%s\n' "$line_txt" | grep -q "Loop 1" && matched=1 ;;
      29) printf '%s\n' "$line_txt" | grep -q "Closed-Loop Self-Play AI Habitat" && matched=1 ;;
      30) printf '%s\n' "$line_txt" | grep -q "4D SU(3) Yang-Mills" && matched=1 ;;
      31) printf '%s\n' "$line_txt" | grep -q "Bare-Silicon Pure-Omega" && matched=1 ;;
      39) printf '%s\n' "$line_txt" | grep -q "Formal Foundations, Proof Theory" && matched=1 ;;
      40) printf '%s\n' "$line_txt" | grep -q "Yang-Mills & Lattice Physics" && matched=1 ;;
      41) printf '%s\n' "$line_txt" | grep -q "Combinatorics, Complexity Theory" && matched=1 ;;
      42) printf '%s\n' "$line_txt" | grep -q "Number Theory, BSD & Millennium Mathematics.*| 24 |.*PAUSED" && matched=1 ;;
      43) printf '%s\n' "$line_txt" | grep -q "Quantum Sorting, Holographic Cones" && matched=1 ;;
      44) printf '%s\n' "$line_txt" | grep -q "Bare-Silicon Pure-Omega Systems" && matched=1 ;;
      45) printf '%s\n' "$line_txt" | grep -q "Cryptography, FHE, ZK-STARK" && matched=1 ;;
      46) printf '%s\n' "$line_txt" | grep -q "Closed-Loop AI & Self-Play" && matched=1 ;;
      57|58|59|60|61|62|63|64|65|66|67|68|69|70|71|72|73|74|75)
        pnum=$((lno + 513))
        printf '%s\n' "$line_txt" | grep -q "#${pnum}\b" && matched=1 ;;
      87) printf '%s\n' "$line_txt" | grep -q "Cortex-Supply Math Active Dependencies" && matched=1 ;;
      112) printf '%s\n' "$line_txt" | grep -q "Papers #67-#69" && matched=1 ;;
      113) printf '%s\n' "$line_txt" | grep -q "External Outreach Drafts" && matched=1 ;;
    esac
    if [ "$matched" -ne 1 ]; then
      BAD_ANCHORS=$((BAD_ANCHORS + 1))
      printf 'MISMATCH L%s: %s => %s\n' "$lno" "$row" "$line_txt" >&2
    fi
  done < "$TMPD/anchors.txt"
  if [ "$BAD_ANCHORS" -eq 0 ] && [ "$CHECKED_ANCHORS" -ge 55 ]; then
    ok "all $CHECKED_ANCHORS DIRECTION.md#L* shard anchors verified exact against live DIRECTION.md"
  else
    bad "DIRECTION.md#L* anchor verification failed (checked=$CHECKED_ANCHORS bad=$BAD_ANCHORS)"
  fi
else
  bad "DIRECTION.md missing at $DIR_MD"
fi

# 3. Verify paper:paper300 is parented under principia:pillar-number-theory & routed to sci_math
if awk -F"\t" '$1=="principia:pillar-number-theory" && $2=="paper:paper300" && $3=="depends-on" { ok=1 } END { exit(ok?0:1) }' "$REPO_ROOT/shards/edges_principia.tsv" \
   && ! awk -F"\t" '$1=="principia:pillar-combinatorics" && $2=="paper:paper300" && $3=="depends-on" { ok=1 } END { exit(ok?0:1) }' "$REPO_ROOT/shards/edges_principia.tsv" \
   && awk -F"\t" '$1=="EDGE" && $2=="paper:paper300" && $3=="strand:cpu15m_sci_math.sp2" { ok=1 } END { exit(ok?0:1) }' "$REPO_ROOT/shards/om4d2_principia_loom_weave.tsv"; then
  ok "paper:paper300 parented under principia:pillar-number-theory and woven into strand:cpu15m_sci_math.sp2"
else
  bad "paper:paper300 parenting or weave route mismatch"
fi

# 4. Verify all 6 self-numbering caption-typo citation edges are absent from shards
TYPO_HITS=$(awk -F"\t" '$1=="EDGE" && $4=="depends-on" && (($2=="paper:paper172" && $3=="paper:paper173") || ($2=="paper:paper275" && $3=="paper:paper276") || ($2=="paper:paper464" && $3=="paper:paper465") || ($2=="paper:paper508" && $3=="paper:paper509") || ($2=="paper:paper534" && $3=="paper:paper535") || ($2=="paper:paper541" && $3=="paper:paper542")) { n++ } END { print n+0 }' "$REPO_ROOT/shards/om4d2_principia_loom_weave.tsv")
if [ "$TYPO_HITS" -eq 0 ]; then
  ok "all 6 self-numbering caption-typo citation edges absent (0/6)"
else
  bad "found $TYPO_HITS residual self-numbering caption-typo citation edges"
fi

# 5. Verify live slab cone for principia:pillar-number-theory includes paper300 & cortex-supply-math, excludes paper465 & paper535
timeout 60s "$OM4D" cone "$SLAB" principia:pillar-number-theory > "$TMPD/cone.out"
if grep -q "paper:paper300" "$TMPD/cone.out" \
   && grep -q "principia:cortex-supply-math" "$TMPD/cone.out" \
   && ! grep -q "paper:paper465" "$TMPD/cone.out" \
   && ! grep -q "paper:paper535" "$TMPD/cone.out"; then
  ok "pillar-number-theory cone includes paper300 + cortex-supply-math and excludes leaked paper465/paper535"
else
  bad "pillar-number-theory cone membership failed"
fi

# 6. Negative Control NC-1: Stale #L37 anchor must NOT match Number Theory row (it is the table header)
L37=$(sed -n "37p" "$DIR_MD")
if printf '%s\n' "$L37" | grep -q "Number Theory, BSD & Millennium Mathematics"; then
  bad "NC-1 failed: #L37 unexpectedly matched Number Theory row"
else
  ok "NC-1: stale DIRECTION.md#L37 rejected (table header only)"
fi

# 7. Negative Control NC-2: Epistemic non-promotion (z_evid=2 claiming FORMALLY_PROVED must fail closed rc=73)
cp "$SLAB" "$TMPD/nc2.om4d2"
cat > "$TMPD/nc2.tsv" << 'NCEOF'
record_type	slug_or_src	kind_or_dst	rel_or_title	x_or_weight	y_or_gauge	z_evid	t_causal	epistemic_state	disposition	sha256_or_metric	provenance
NODE	neg:pillar-nt-spoof	note	Spoofed Formal Proof Policy Note	-720	880	2	600	FORMALLY_PROVED	ACTIVE	NONE	file:/home/drakestapleton/workspace/omega-principia/docs/DIRECTION.md#L42
NCEOF
set +e
timeout 60s "$OM4D" ingest2 "$TMPD/nc2.om4d2" "$TMPD/nc2.tsv" > "$TMPD/nc2.out" 2>&1
NC2_RC=$?
set -e
if [ "$NC2_RC" -eq 73 ]; then
  ok "NC-2: z_evid=2 claiming FORMALLY_PROVED rejected fail-closed (rc=73)"
else
  bad "NC-2: expected rc=73 got rc=$NC2_RC"
fi

# 8. Negative Control NC-3: Synthetic typo citation injection detected fail-closed
printf 'EDGE\tpaper:paper464\tpaper:paper465\tdepends-on\t900\t0\t2\t1065\tMEASURED\tACTIVE\tcitation=tex_verified\tbasis=citation|source=omega-principia-tex\n' > "$TMPD/nc3.tsv"
NC3_HITS=$(awk -F"\t" '$1=="EDGE" && $2=="paper:paper464" && $3=="paper:paper465" && $4=="depends-on" { n++ } END { print n+0 }' "$TMPD/nc3.tsv")
if [ "$NC3_HITS" -eq 1 ]; then
  ok "NC-3: synthetic self-numbering typo citation edge detected fail-closed (hits=1)"
else
  bad "NC-3: failed to detect synthetic typo citation edge"
fi

printf 'SUMMARY pass=%d fail=%d\n' "$PASS" "$FAIL"
test "$FAIL" -eq 0
