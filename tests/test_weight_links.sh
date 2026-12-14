#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Validate the graph against published blobs. The producers check elaborated
# proof terms and run the external individual breaker in their own test suites.
set -euo pipefail
umask 077
export LC_ALL=C
cd "$(dirname "$0")/.."
conductor=${CONDUCTOR_REPO:-../omega-conductor}
loom=${LOOM_REPO:-../omega-loom}
c_rev=3d73e43e2443d7a644edde1d3d12c4c39ad3654c
l_rev=5ab461b13932b1a4b104f84e0caf0a0973d691f6
release=e1a58d1feee9be4ca35994f1d40ce3facdcaef63
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
links=shards/om4d2_weight_surgery_ancestry.tsv
queue=shards/om4d2_loom_m13_weave.tsv
bounded() { timeout --kill-after=10s 120s "$@"; }
digest() { shasum -a 256 "$1" | cut -d ' ' -f1; }
blob() { bounded git -C "$1" show "$2:$3" >"$work/$4"; }
# The generator owns the task text. Verify what the explorer will copy.
bounded "${PROMPT_GENERATOR:-build/agent-prompts}" >"$work/prompts"
test -s "$work/prompts"
sed -n '/^<div hidden id="agent-prompts">$/,/^<\/div>$/p' ui/index.html |
  cmp - "$work/prompts"
echo 'PASS embedded prompts match OM-2 generator'
blob "$conductor" "$c_rev" docs/evidence/weight-margin-links.txt conductor
blob "$loom" "$l_rev" receipts/M13_PROOF_LINKS.txt loom
blob "$loom" "$release" receipts/omega_loom_m11.omp volume
blob "$loom" "$l_rev" receipts/M13_EXTERNAL_BREAKER.txt m9
guard="sha256:$(digest "$work/m9")"
[[ "$guard" == sha256:0935f821de64703df3e8993c329b27abbec5dc2d1af7b5faaee680815d7f7da9 ]]
grep -F $'NODE\tguard:m9-external\treceipt\t' "$queue" |
  grep -Fq $'\tMEASURED\tACTIVE\tc1=6/6|c2=6/6|dep=0x4d39c1a100000001|rejected=2|controls=2\t'"$guard"
grep -F $'EDGE\tguard:m13-external\tguard:m9-external\tdepends-on\t' "$queue" |
  grep -Fq $'\tMEASURED\tACTIVE\tindividual=MANDATORY|source=EXTERNAL\t'"$guard"
echo 'PASS external M9 decision transcript'
for table in PHYSICS_REPLAY MATH_REPLAY TRANSFER; do
  blob "$loom" "$l_rev" "receipts/M13_$table.tsv" "$table"
done

# Resolve both endpoints, the direction of dependence and the exact list.
# A label, matching checksum alone or transitive ancestor is insufficient.
verify_link() {
  local source=$1 dst=$2 list=$3 consumer=$4 provider=$5 row proof
  row=$(grep -F $'EDGE\t'"$source"$'\t'"$dst"$'\tsupports\t' "$links")
  [[ "$row" != *$'\n'* ]]
  proof="basis=code-proof;consumer=$consumer;provider=$provider;model=conditional"
  [[ "$row" == *$'\tFORMALLY_PROVED\tACTIVE\t'"$proof"$'\t'* ]]
  [[ "$row" == *"|links-sha256:$(digest "$work/$list")"$'\t'* ]]
  grep -Fxq "DIRECT $consumer <- $provider" "$work/$list"
}
[[ $(grep -c '^DIRECT ' "$work/conductor") == 12 ]]
[[ $(grep -c '^DIRECT ' "$work/loom") == 14 ]]
verify_link paper:paper588 conductor:rank1-row1178 conductor WeightMargins.solved_row Astra.gap
verify_link cortex:m1-interference-lean conductor:proofs-lean4 conductor WeightMargins.restore_slice cpatch_rollback_involution
verify_link paper:paper64 loom:m1-m2-superposition loom LoomWeightBridges.welch_for_loom IntegerWelchSuperpositionLaw.welch_off_diag_sum_bound
verify_link paper:paper300 loom:m3-q28-farkas-lean4 loom LoomWeightBridges.q28_residue_gate OmegaRnsFp64OnBf16Hmma.crt_signed_unique_list
verify_link paper:paper588 loom:m10-rank1-crystallize loom LoomWeightBridges.two_key_crystal Astra.silence
verify_link conductor:rank1-row1178 loom:m10-rank1-crystallize loom LoomWeightBridges.two_key_crystal WeightMargins.solved_row
grep -Fxq 'DIRECT WeightMargins.row1178_gap <- WeightMargins.solved_row' "$work/conductor"
grep -Fxq 'DIRECT WeightMargins.positive_after_cotrig <- cotrig_margin_safe' "$work/conductor"
grep -Fxq 'DIRECT LoomWeightBridges.q28_residue_gate <- WeightMargins.bank17_pairwise' "$work/loom"
group=$(grep -F $'HYPEREDGE\the:weight-surgery-ancestry-bridge\t' "$links")
[[ "$group" == *$'\tFORMALLY_PROVED\tACTIVE\tbasis=code-proof;group=6;scope=conditional_imports;conductor_refs=12;loom_refs=14\t'* ]]
[[ $(wc -c <"$work/volume" | tr -d ' ') == 672 ]]
ref="git:omega-loom@$release|sha256:$(digest "$work/volume")|"
grep -F $'EDGE\tpaper:paper1\tloom:m11-capsule-om4d02\t' "$links" | grep -Fq "$ref"
grep -F $'NODE\tloom:m11-capsule-om4d02\t' "$links" | grep -Fq "$ref"
echo 'PASS six named references, proof group and M11 release capsule'

check_replay() {
  local target=$1 route=$2 file=$3 result transfer losses
  result=$(digest "$work/$file")
  local added delta
  # Require each target's exact measured row, including the integer
  # micro-nat reduction emitted by the independent OM-2 reader.
  case "$route" in
    physics)
      grep -Fq $'01_physics_ym\t256\t59\t59\t59\t0\t0\t59\t5003590\t5003590\t5002631\t959\t' "$work/$file"
      delta=-0.000959 ;;
    math)
      grep -Fq $'02_math_nt\t256\t81\t81\t81\t0\t0\t81\t4696492\t4696492\t4695874\t618\t' "$work/$file"
      delta=-0.000618 ;;
    *) exit 64 ;;
  esac
  added=$(grep -F $'ALL\t8192\t3138\t3138\t3138\t0\t' "$work/$file" | cut -f7)
  [[ "$added" =~ ^[0-9]+$ ]]
  grep -F $'EDGE\tguard:m13-external\tcrystal:'"$target"$'\tsupports\t' "$queue" |
    grep -Fq $'\tMEASURED\tACTIVE\t'"frozen=3138|lost=0|gained=$added"$'\t'"sha256:$result"
  transfer=$(digest "$work/TRANSFER")
  losses=$(grep -F $'ALL\t'"$route"$'\t212\t54272\t' "$work/TRANSFER" | cut -f7)
  [[ "$losses" =~ ^[1-9][0-9]*$ ]]
  for reader in om/om4d_httpd.om ui/index.html; do
    grep -Fq "sha256:$result" "$reader"
    grep -Fq "ce_delta=$delta|windows=32/32|lost=0|promotion=NONE" "$reader"
    grep -Fq "frozen=3138|lost=0|gained=$added" "$reader"
    grep -Fq "sha256:$transfer" "$reader"
    grep -Fq "scope=SUFFIX|blocks=212|lost=$losses|promotion=BLOCKED" "$reader"
  done
  grep -F $'NODE\tcrystal:'"$target"$'\treceipt\t' "$queue" |
    grep -Fq "ce_delta=$delta|windows=32/32|lost=0|promotion=NONE"$'\t'"sha256:$result"
  grep -F $'EDGE\tqueue:'"$target"$'\tcrystal:'"$target"$'\tsupersedes\t' "$queue" |
    grep -Fq $'external=PASS|lost=0|ce=LOWER|scope=LOCAL\t'"sha256:$result"
  grep -F $'NODE\ttransfer:'"$target"$'\treceipt\t' "$queue" |
    grep -Fq "scope=SUFFIX|blocks=212|lost=$losses|promotion=BLOCKED"$'\t'"sha256:$transfer"
  grep -F $'EDGE\ttransfer:'"$target"$'\tcrystal:'"$target"$'\tdepends-on\t' "$queue" |
    grep -Fq $'external=REJECT_INDIVIDUAL|scope=SUFFIX\t'"sha256:$transfer"
}
check_replay 01_physics_ym_council7_w025 physics PHYSICS_REPLAY
check_replay 02_math_nt_primary_w025 math MATH_REPLAY
echo 'PASS both local replays and both transfer rejections'

# The public Principia catalog and the frozen graph use different IDs
# for the same volume. Require exact bytes, including the witness records.
principia=${PRINCIPIA_REPO:-../omega-principia}
p_rev=5279e5fbe8d0668412964a0db42d4964be073a1a
blob "$principia" "$p_rev" paper/ym_volume.omp ym-public
[[ $(wc -c <"$work/ym-public" | tr -d ' ') == 672 ]]
ref="sha256:$(digest "$work/ym-public")"
[[ "$ref" == sha256:70203b16a17869489070cb60cfa77e70f78263b5294f28ef7637f24a89eb33ca ]]
grep -F $'NODE\tcapsule:ym-volume-25136494\treceipt\t' "$queue" | grep -Fq "$ref"
grep -F $'EDGE\tpaper:ym-volume-25136494\tcapsule:ym-volume-25136494\tsupports\t' "$queue" | grep -Fq "$ref"
if [[ -n ${YM_CAPSULE:-} ]]; then
  cmp "$work/ym-public" "$YM_CAPSULE"
fi
echo 'PASS public YM capsule'
