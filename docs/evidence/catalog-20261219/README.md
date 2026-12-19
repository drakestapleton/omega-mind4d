# Principia catalog reconciliation, 2026-12-19

The overlay adds 37 version DOIs missing from the 593-paper graph. The local catalog was omega-principia f97dcddf. Paper metadata comes from the Principia HTML cards checked against the JSON publication join. New paper claims remain UNTESTED at z=0. The 37 title-based strand assignments are editorial inferences (INFERRED at z=1). These links do not establish model retention, scientific validity or new citations.

Run on a copy of the graph with the current OM4D02 reader. Verify before replacing any live slab.

```sh
cp data/mindmap.om4d2 candidate.om4d2
build/om4d ingest2 candidate.om4d2 shards/om4d2_catalog_20261219.tsv
build/om4d verify candidate.om4d2
```

On the source graph (header bd8ca13c, payload 765ca0f6) the result had 1,287 nodes, 3,176 edges and 35 hyperedges (header 7d926d39, payload 2bcfa464). A second ingestion skipped all 74 additions and produced identical bytes. Original node and edge prefixes and the full hyperedge list matched the original HTTP export. The publication endpoint reported 630 catalog papers, 630 matched and woven, zero missing and zero conflicting x0 values. 39 preexisting graph nodes lack x0. No missing values were invented.

The HTTP gate now requires the server's fifth argument to specify the trusted JSON catalog. The recorded run used the seeded compiler from omega-mv 83b1deb94 on AArch64 Linux. Run `sh tests/gate_a10_mind4d.sh` against that local server to repeat the live checks.
