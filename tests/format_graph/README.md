# Projecting om-huskd format plans into Mind4D

Use this reader to find the projects affected by a format change. It produces a fresh, isolated pair of Mind4D shards and an ordered queue. The input comes from one completed `om-huskd cycle` in Omega Harness. Keep the plan and its proof audit together.

## Reproduce

From the repository root on Linux AArch64, set `RUN` to the run directory and point `EV` at the native Evidentia checkout. The test needs the seeded compiler, Inspector, the native verifier and store, Bazinga, Lean and QEMU for the x86-64 parity check.

```sh
make -C tests/format_graph verify EV="$EV"
B="$PWD/build/format_graph"
(cd "$RUN" && test -f DONE && sha256sum -c SHA256SUMS)
"$B/format_graph" queue "$RUN/proofs.tsv" < "$RUN/plan.tsv"
"$B/check" verify "$RUN/nodes.tsv" "$RUN/edges.tsv"
d=$(mktemp -d)
"$B/om4d" init "$d/formats.om4d"
"$B/om4d" ingest "$d/formats.om4d" "$RUN/nodes.tsv" "$RUN/edges.tsv"
"$B/om4d" verify "$d/formats.om4d"
```

Use `make -C tests/format_graph macos` for an ad hoc signed Apple Silicon build. For a production pass, supply the independently checked Linux executable and its SHA-256 to the producer. No process in this directory connects to a running server or writes a live graph.

## How to read the output

`format_graph nodes|edges|queue|report [proofs.tsv]` reads the complete ten-column plan on standard input. The audit is optional for exploration. `gate` requires it and emits the same counts as `report`. Only exit zero means there is no pending hold, stage or test. Exit 76 means a hold. Exit 78 means staged work or a test remains. Reports alone are informational. Other errors include usage (64), malformed data (65), unreadable input (66) and capacity or I/O failures. Failed validation emits no graph rows.

Each pinned repository gets an `inv:` node. Each distinct marker gets a `format:` node, including unregistered markers. One directed `depends-on` edge per pair carries its head, reference counts, action and proof observations. Static matches are leads. A literal scores 1000 and an indirect source match scores 500. These weights distinguish evidence types and do not estimate probabilities. Zero gauge and time coordinates 1 then 2 describe the direction of the dependency. Build a new slab when a head changes. Equal slugs across successive snapshots would otherwise hide new provenance.

Repeated references retain the strongest action in this order, from highest to lowest.

1. `QUARANTINE` holds the proposed migration or a proof observation.
2. `STAGE` requests inspection of the candidate patch.
3. `TEST` requests a consumer check.
4. `REPORT` flags a pilot or an unregistered literal.
5. `TRACK` records an unchanged dependency and stays out of the queue.

The reader checks order, project identity, exact commits, proof paths, counts, end markers, action combinations and the two required mutant refusals. Every proof consumer needs an observation or an explicit missing row. An audit can raise a hold. A successful replay cannot clear a specification change. The producer verifies proof bytes. This reader checks the structure and consistency of its results. It cannot authenticate a fabricated plan and audit pair. Keep both in the private run directory.

## Replay on 14 December 2026

The proof-specification and new-marker replay used 869 eligible public repositories. There were 12,360 active reference rows and 129 distinct marker candidates. The shard validator accepted 998 nodes and 834 local causal edges. Re-ingesting the pair added zero nodes or edges and preserved slab SHA-256 `852bdf88f93721310aee29b78fea0f2b67549dec3ced5d6d41c56b9b236e7ad8`. The queue contained 11 holds, one test and 94 informational reports. In a comparison with identical registry and specification inputs, four project and format pairs contained proof holds.

`sample.tsv` and `audit.tsv` contain invented identities for parser tests. The gate checks the exact queue, Linux x86-64 parity, malformed records, mixed commits, truncated counts, surviving mutants, and all three gate statuses. The independent Lean model covers priority, ordering and capacity. The native slab proves the three clearance conditions and count identities. Neither proof covers parsing, Git or an arbitrary consumer's behavior. The executable tests cover these boundaries separately.
