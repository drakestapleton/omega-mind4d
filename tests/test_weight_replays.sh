#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Independent HTTP checks against small, private, regenerated OM4D02 slabs.
# No requests to the live server. The test owns only its temporary child.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
work=$(mktemp -d)
child=
stop_server() {
  if [[ -n "$child" ]]; then
    kill -TERM "$child" 2>/dev/null || :
    wait "$child" 2>/dev/null || :
    child=
  fi
}
trap 'stop_server; rm -rf -- "$work"' EXIT
httpd=${OM4D_HTTPD:-build/om4d-httpd}
port=${OM4D_TEST_PORT:-18276}
url=http://127.0.0.1:$port
slab=$work/test.om4d2
shard=shards/om4d2_loom_m13_weave.tsv
bounded() { timeout --kill-after=10s 120s "$@"; }
[[ -z $(ss -ltnH "sport = :$port") ]]
probe() {
  local label=$1 change=$2 queue=$3 replay=$4 paper=$5 transfers=${6:-2}
  sed "$change" "$shard" >"$work/$label.tsv"
  slab="$work/$label.om4d2"
  bounded build/om4d init2 "$slab" >/dev/null
  bounded build/om4d ingest2 "$slab" "$work/$label.tsv" >/dev/null
  bounded build/om4d verify "$slab" >/dev/null
  timeout --kill-after=2s 15s "$httpd" "$slab" "$PWD/ui/index.html" "$port" >"$work/server" 2>&1 &
  child=$!
  curl -fs --noproxy '*' --max-time 3 --retry 2 --retry-connrefused --retry-delay 1 \
    "$url/api/gaps" >"$work/gaps" || { cat "$work/server"; exit 1; }
  kill -0 "$child"
  grep -Fq "READY 127.0.0.1:$port " "$work/server"
  stop_server
  jq -e --arg only "${7:-queue:01_physics_ym_council7_w025}" --argjson queue "$queue" --argjson replay "$replay" --argjson paper "$paper" --argjson transfers "$transfers" '
    .crc_ok == true and .format == "OM4D02" and
    .summary.crystallization_queue == $queue and (.crystallization_queue|length) == $queue and
    .summary.unencapsulated_papers == $paper and (.unencapsulated_papers|length) == $paper and
    .summary.local_replays == $replay and (.local_replays|length) == $replay and
    .summary.transfer_rejections == $transfers and (.transfer_rejections|length) == $transfers and
    (if $queue == 1 then
       .crystallization_queue[0].slug == $only and
       .local_replays[0].slug == "crystal:02_math_nt_primary_w025"
     else true end)' "$work/gaps" >/dev/null ||
    { echo "$label failed"; jq '.summary' "$work/gaps"; exit 1; }
  echo "PASS $label"
}

# change, expected open items, measured replays and unresolved capsules
probe complete '' 0 2 0
probe stripped '/^# Local replay supplement/,$d' 2 0 1 0
probe missing '/^EDGE.*queue:01.*supersedes/d' 1 1 0
probe stale '/^NODE.*queue:01/s/SUPERSEDED/ACTIVE/' 1 1 0
probe unrelated 's/crystal:01_physics/crystal:01_other/g' 1 1 0 1
probe swap '/^EDGE.*queue:01.*supersedes/s/lost=0/lost=1/' 1 1 0
probe partial 's/-0.000959|windows=32/-0.000959|windows=31/' 1 1 0
probe tie 's/-0.000959/-0.000000/' 1 1 0
probe positive 's/-0.000959/+0.000959/' 1 1 0
probe nondigit 's/-0.000959/-0.00095x/' 1 1 0
probe unmeasured '/^EDGE.*queue:01.*supersedes/s/MEASURED/INFERRED/' 1 1 0
probe promotion '/^NODE.*crystal:01/s/promotion=NONE/promotion=LIVE/' 1 1 0
probe coherent_false_hash 's/sha256:32ef/sha256:42ef/g' 1 1 0
probe coherent_false_delta 's/-0.000959/-0.000958/g' 1 1 0
probe wrong_equal_count '/^EDGE.*guard:m13-external.*crystal:01/s/gained=4/gained=5/' 1 1 0
probe unregistered 's/01_physics_ym_council7_w025/01_physics_unchecked/g' 1 1 0 1 queue:01_physics_unchecked
probe wronghash '/^EDGE.*queue:01.*supersedes/s/sha256:32ef/sha256:42ef/' 1 1 0
probe badhex 's/sha256:32ef/sha256:g2ef/g' 1 1 0
probe short 's/sha256:32ef/sha256:2ef/g' 1 1 0
probe no_dependency '/^EDGE.*guard:m13-external.*guard:m9-external/d' 2 0 0
probe self_issued 's/individual=MANDATORY|source=EXTERNAL/individual=OPTIONAL|source=INTERNAL/' 2 0 0
probe wrong_parent 's/dep=0x4d39c1a100000001/dep=0x4d39c1a100000002/' 2 0 0
probe wrong_guard_hash 's/sha256:0935/sha256:1935/g' 2 0 0
probe fewer_protected 's/retained=3138/retained=3137/' 2 0 0
probe missing_support '/^EDGE.*guard:m13-external.*crystal:01/d' 1 1 0
probe partial_support '/^EDGE.*guard:m13-external.*crystal:01/s/lost=0/lost=1/' 1 1 0
probe over_support '/^EDGE.*guard:m13-external.*crystal:01/s/gained=4/gained=5055/' 1 1 0
probe wrong_support '/^EDGE.*guard:m13-external.*crystal:01/s/sha256:32ef/sha256:42ef/' 1 1 0
probe missing_capsule '/^EDGE.*purpose=provenance_only/d' 0 2 1
probe wrong_capsule '/^EDGE.*purpose=provenance_only/s/sha256:702/sha256:102/' 0 2 1
probe valid_wrong_root 's/root=0xda3/root=0xba3/' 0 2 1
probe substituted_capsule 's/sha256:702/sha256:102/g' 0 2 1
probe malformed_root 's/root=0xda3/root=0xza3/' 0 2 1
probe stale_capsule '/^NODE.*capsule:ym-/s/MEASURED/INFERRED/' 0 2 1
probe active_gap '/^EDGE.*R_trunc=1/s/SUPERSEDED/ACTIVE/' 0 2 1
probe loss_nulled '/^NODE.*transfer:01/s/lost=[0-9][0-9]*/lost=0/' 0 2 0 1
probe loss_impossible '/^NODE.*transfer:01/s/lost=[0-9][0-9]*/lost=54273/' 0 2 0 1
probe wrong_suffix_count '/^NODE.*transfer:01/s/lost=5/lost=4/' 0 2 0 1
probe wrong_suffix_digest '/transfer:01/s/sha256:3239/sha256:3339/' 0 2 0 1
probe wrong_sha '/^EDGE.*transfer:01/s/sha256:/sha256:0/' 0 2 0 1
probe fake_pass '/^EDGE.*transfer:01/s/REJECT_INDIVIDUAL/PASS/' 0 2 0 1
probe wrong_route 's/transfer:01_physics/transfer:01_other/g' 0 2 0 1
probe missing_result '/^EDGE.*transfer:01/d' 0 2 0 1
probe transfer_unmeasured '/^NODE.*transfer:01/s/MEASURED/INFERRED/' 0 2 0 1
echo 'PASS local replay, transfer and capsule evidence'
