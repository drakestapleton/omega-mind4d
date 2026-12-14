#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Black-box checks of a read-only endpoint on private synthetic input.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
pid=
stop_server() {
  if [[ -n "$pid" ]]; then
    kill -TERM "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    pid=
  fi
}
trap 'stop_server; rm -rf -- "$tmp"' EXIT
port=${OM4D_PUBLICATIONS_PORT:-18154}
[[ "$port" =~ ^[1-9][0-9]{3,4}$ && -z $(ss -H -ltn "sport = :$port") ]]
bin=${OM4D_HTTPD:-build/om4d-httpd}
base="http://127.0.0.1:$port"
catalog="$tmp/catalog"
slab="$tmp/fixture.om4d2"
cat >"$tmp/original" <<'END'
{
 "library": "fixture", "generator": "fixture",
 "total_papers": 2, "latest_paper_number": 21,
 "total_lean_theorems": 2, "total_negative_controls": 0, "verified_nodes": 1,
 "papers": [
  {"id":"paper21_alpha","doi":"10.5281/zenodo.80000001","zenodo_url":"https://zenodo.org/records/80000001","alphaxiv_url":"","lean_theorems":1,"zenodo_omh08_x0":"0xaaaaaaaaaaaaaaaa","omh08_x0":"0xbbbbbbbbbbbbbbbb"},
  {"id":"paper21_beta","doi":"10.5281/zenodo.80000002","zenodo_url":"https://zenodo.org/records/80000002","alphaxiv_url":"","lean_theorems":1,"omh08_x0":"0xcccccccccccccccc"}
 ]
}
END
head -n 1 shards/om4d2_loom_m13_weave.tsv >"$tmp/rows"
printf 'NODE\tpaper:fixture-a\tpaper\tLinked DOI\t10\t10\t1\t1\tMEASURED\tACTIVE\tfixture\tdoi:10.5281/zenodo.80000001|omh08:0xbbbbbbbbbbbbbbbb\n' >>"$tmp/rows"
printf 'NODE\tpaper:fixture-b\tpaper\tOutside catalog\t20\t20\t1\t2\tMEASURED\tACTIVE\tfixture\tdoi:10.5281/zenodo.80000003\n' >>"$tmp/rows"
build/om4d init2 "$slab" >/dev/null
build/om4d ingest2 "$slab" "$tmp/rows" >/dev/null
cp "$slab" "$tmp/before"
start_server() {
  timeout --kill-after=2s 48s "$bin" "$slab" "$PWD/ui/index.html" "$port" "$@" >"$tmp/log" 2>&1 &
  pid=$!
  curl --noproxy '*' -fs --retry-connrefused --retry 2 --max-time 5 "$base/api/graph" >"$tmp/graph"
  kill -0 "$pid"
  grep -Fq "READY 127.0.0.1:$port " "$tmp/log"
}
expect_status() {
  local got
  got=$(curl --noproxy '*' -sS --max-time 4 -o "$tmp/out" -w '%{http_code}' -X "${3:-GET}" "$base/api/publications")
  [[ "$got" = "$1" ]] || { echo "FAIL $2 expected $1 got $got" >&2; exit 1; }
  if [[ "$1" = 409 || "$1" = 503 ]]; then
    jq -e '(.error | startswith("publication_catalog_")) and (has("papers") | not)' "$tmp/out" >/dev/null
  fi
  echo "PASS $2 HTTP $1"
}
start_server
expect_status 503 no-argument
stop_server
start_server "$tmp/no-collider" "$catalog"
expect_status 503 no-file
cp "$tmp/original" "$catalog"
expect_status 200 same-printed-number
jq -e --slurpfile graph "$tmp/graph" '
  .schema=="OM4D02_PUBLICATIONS_V1" and .snapshot_crc32c==$graph[0].snapshot_crc32c and
  (.catalog_crc32c | test("^[0-9a-f]{8}$")) and .catalog_papers==2 and .graph_papers==2 and
  .matched==1 and .matched_woven==0 and .missing_nodes==1 and .graph_only_nodes==[2] and
  .separate_releases==1 and .graph_x0_mismatches==0 and .graph_without_x0==0 and
  .papers[0].zenodo_omh08_x0=="0xaaaaaaaaaaaaaaaa" and .papers[0].omh08_x0==.papers[0].graph_omh08_x0 and
  .papers[0].node==1 and .papers[0].woven==0 and .papers[1].node==0 and .papers[1].woven==0' "$tmp/out" >/dev/null
cp "$tmp/out" "$tmp/report"
expect_status 405 post POST
sed 's/bbbbbbbbbbbbbbbb/cccccccccccccccc/' "$tmp/original" >"$catalog"
expect_status 200 reload
jq -e --slurpfile first "$tmp/report" '.catalog_crc32c!=$first[0].catalog_crc32c and .graph_x0_mismatches==1' "$tmp/out" >/dev/null
sed 's/80000002/80000001/g' "$tmp/original" >"$catalog"
expect_status 409 duplicate-doi
sed 's@records/80000002@records/80000004@' "$tmp/original" >"$catalog"
expect_status 409 url-disagreement
sed 's/paper21_beta/paper21_/' "$tmp/original" >"$catalog"
expect_status 409 empty-id-suffix
sed 's/paper21_beta/paper21_<beta>/' "$tmp/original" >"$catalog"
expect_status 409 invalid-id
sed 's/aaaaaaaaaaaaaaaa/0000000000000000/' "$tmp/original" >"$catalog"
expect_status 409 empty-release-id
sed 's/cccccccccccccccc/cccccccccccccccG/' "$tmp/original" >"$catalog"
expect_status 409 bad-replay-id
sed 's/"total_papers": 2/"total_papers": 3/' "$tmp/original" >"$catalog"
expect_status 409 count-drift
sed '$d' "$tmp/original" >"$catalog"
expect_status 409 truncated
cat "$tmp/original" "$tmp/original" >"$catalog"
expect_status 409 trailing
dd if=/dev/zero of="$catalog" bs=1048576 count=1 2>/dev/null
expect_status 503 size-bound
cp "$tmp/original" "$catalog"
expect_status 200 restored
cmp "$tmp/report" "$tmp/out"
cmp "$tmp/original" "$catalog"
cmp "$tmp/before" "$slab"
stop_server
sed 's/80000003/80000001/' "$tmp/rows" >"$tmp/doubled"
slab="$tmp/duplicate.om4d2"
build/om4d init2 "$slab" >/dev/null
build/om4d ingest2 "$slab" "$tmp/doubled" >/dev/null
start_server "$tmp/no-collider" "$catalog"
expect_status 409 ambiguous-graph
echo 'PASS DOI join, snapshot, scope, fixed files and no mutation'
