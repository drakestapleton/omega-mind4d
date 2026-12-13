# omega-mind4d (`OM4D01` / `OM4D02`)

`omega-mind4d` turns scattered notes, papers, repositories, mechanistic circuits, Loom strand shards, and daily session logs into a single verifiable 4D knowledge graph where every causal dependency respects time, higher-order `|S| >= 3` interactions stay explicit hyperedges, epistemic states stay strictly separated from claim dispositions, and nonzero discrete `Z_4` gauge holonomy loops surface as `INVESTIGATION_CANDIDATE` signals rather than automatic contradictions.

Everything in the engine, CLI, local HTTP explorer, and exported self-verifying graph units is written in Pure Seeded Omega (`OM-2`) compiled by `/home/drakestapleton/omega-mv/seed/out/omc` (`6ac2b1e7...`, zero C, zero `gcc`, zero Python).

## What This Unlocks

- **100% backward-compatible `OM4D02` upgrade:** Existing `OM4D01` binary slabs continue to load, verify CRC-32C, run holonomy, and pass all `43/43` legacy checks untouched, with an explicit verified `om4d migrate` path into `OM4D02`.
- **Six explicit epistemic states orthogonal to claim disposition + 9-class necessity:** Every node, edge, and hyperedge carries one of 6 epistemic states (`FORMALLY_PROVED`, `MEASURED`, `INFERRED`, `HYPOTHESIZED`, `CONTRADICTED`, `UNTESTED`), independent operational and claim dispositions (`SUPPORTED`, `CONTRADICTED`, `INCONCLUSIVE`, `UNRESOLVED`, `ACTIVE`, `CONDITIONAL`, `INVESTIGATION_CANDIDATE`, `QUARANTINED`, `SUPERSEDED`, `REJECTED_ARCHIVE`), and 9-class Computational Necessity metadata (`Essential`, `Redundant`, `Identity`, `Dormant`, `Conditional`, `Cooperative`, `Interfering`, `Reconstructible`, `Unknown`), guarded fail-closed by the epistemic non-promotion gate (`rc=73`).
- **Explicit higher-order hyperedges (`|S| >= 3`):** Mobius strand interactions (`3..64` distinct members) are stored as first-class `HYPEREDGE` records in `OM4D02` slabs and exported in `/api/graph`, never flattened into pairwise edges (`rc=74` on `|S| < 3` or duplicate members).
- **Strict separation of `Z_4` holonomy vs validated contradiction:** Nonzero `Z_4` holonomy cycles (`H(C) != 0 mod 4`) are explicitly tagged `INVESTIGATION_CANDIDATE` (`validated_contradiction=false`), never auto-labeled validated contradictions without a claim-level `contradicts` edge or `CONTRADICTED` receipt.
- **Loom Observatory 4D UI (`ui/index.html`):** Zero-CDN dark glass Canvas with a 4D coordinate scrubber, 6 epistemic state legend/filter chips, all 7 independent observatory view filters (including Hidden / Centered-Logit / Fisher interference geometry selector), explicit hyperedge hub rendering, and a node/edge/hyperedge evidence inspector.
- **Formal Lean 4.36.0 kernel proofs:** `proofs/Mind4DLaw.lean` verifies the causal lightcone partial order, unique active supersede tip, `Z_4` gauge-transform invariance, Castagnoli CRC-32C single-bit tamper detection, `OM4D02` epistemic non-promotion, higher-order Mobius triple non-collapsibility, and holonomy-vs-contradiction separation (`sorry_count: 0`, `native_decide_count: 0`, `axioms: [propext, Classical.choice, Quot.sound]`, `broken_model_controls`: 11 `neg_ctrl_*` counterexamples refuted).

## Repository Layout

| Path | Role |
|---|---|
| `spec/OM4D01.md` | Canonical `OM4D01` binary slab layout, `Z_4` gauge rules, lightcone invariants, and TSV shard schema |
| `spec/OM4D02.md` | Backward-compatible `OM4D02` binary slab layout, 6 epistemic states, 9-class necessity, `|S|>=3` hyperedges, and non-promotion gate |
| `om/om4d_core.om` | Pure Seeded OM-2 core: CRC-32C, FNV-64, `OM4D01`/`OM4D02` codec, unified `ingest2`, hyperedges, CSR graph, holonomy engine, OM-2/JSON exporters |
| `om/om4d_cli.om` | Pure Seeded OM-2 CLI driver concatenated after `om/om4d_core.om` to produce `build/om4d` |
| `om/om4d_httpd.om` | Pure Seeded OM-2 localhost HTTP explorer server (`build/om4d_httpd`, `build/om4d-httpd`) supporting `OM4D01` and `OM4D02` |
| `ui/index.html` | Self-contained zero-CDN interactive 4D Canvas + Loom Observatory UI |
| `proofs/Mind4DLaw.lean` | Standalone Lean 4.36.0 formalization of `OM4D01`/`OM4D02` laws and 11 broken-model negative controls |
| `shards/*.tsv` | Provenance-backed 4D node/edge shards (`basis=citation\|`, `basis=code-proof\|`, `basis=thematic\|`) plus unified `OM4D02` ancestry shard `shards/om4d2_weight_surgery_ancestry.tsv` |
| `tests/test_core.sh` | POSIX `OM4D01` positive + negative control suite (43 checks) |
| `tests/test_om4d02.sh` | POSIX `OM4D02` positive + negative control suite (39 checks: migration, 6 epistemic states, 9 necessity classes, hyperedges, non-promotion, httpd smoke, Lean 4) |
| `docs/evidence/` | Verification receipts and `SHA256SUMS.txt` |

## Build and Verify (`om4d` & `om4d_httpd`)

```sh
# 1. Static hazard scan (must return CLEAN, rc=0, call_cycles=0, reg_over=0, decl_after_fn=0)
timeout 60s ~/.local/bin/omega-inspector scan --strict om/om4d_core.om --json
timeout 60s ~/.local/bin/omega-inspector scan --strict om/om4d_cli.om --json
timeout 60s ~/.local/bin/omega-inspector scan --strict om/om4d_httpd.om --json

# 2. Compile Pure Seeded OM-2 static AArch64 ELF binaries
mkdir -p build
cat om/om4d_core.om om/om4d_cli.om | /home/drakestapleton/omega-mv/seed/out/omc > build/om4d
chmod +x build/om4d
/home/drakestapleton/omega-mv/seed/out/omc < om/om4d_httpd.om > build/om4d_httpd
chmod +x build/om4d_httpd
cp build/om4d_httpd build/om4d-httpd

# 3. Run full OM4D01 (43 checks) + OM4D02 (39 checks) positive & negative control suites
sh tests/test_core.sh
sh tests/test_om4d02.sh
```

## CLI Reference (`build/om4d`)

| Command | Purpose |
|---|---|
| `build/om4d init <slab>` | Create an empty CRC-32C protected `OM4D01` binary slab |
| `build/om4d init2 <slab.om4d2>` | Create an empty CRC-32C protected `OM4D02` binary slab |
| `build/om4d migrate <in.om4d> <out.om4d2>` | Lossless verified migration from `OM4D01` to `OM4D02` preserving exact IDs, hashes, and parity |
| `build/om4d ingest <slab> <n1.tsv> <e1.tsv> [...]` | Idempotently ingest `OM4D01` shard pairs (all nodes first, then all edges) |
| `build/om4d ingest2 <slab.om4d2> <shard1.tsv> [...]` | Idempotently ingest unified 12/13/14-col `OM4D02` shards (`NODE`, `EDGE`, `HYPEREDGE`) fail-closed |
| `build/om4d add-node <slab> <slug> <kind> <title> <x> <y> <z> <t> <source>` | Append a single node with full bounds and FNV-64 validation |
| `build/om4d add-link <slab> <src> <dst> <rel> <weight> [gauge] <prov>` | Append a single directed edge (refuses lightcone, supersede, or cycle violations) |
| `build/om4d add-hyperedge <slab.om4d2> <slug> <m1,m2,m3,...> <rel> <wt> <g> <z> <t> <ep> <disp> <metric> <prov> [comp_class]` | Append a verified higher-order `\|S\| >= 3` hyperedge (`rc=74` on `< 3` or duplicate members) |
| `build/om4d verify <slab>` | Auto-detect `OM4D01`/`OM4D02` and verify framing, CRC-32C, FNV-64, epistemic non-promotion, hyperedges, lightcone, and causal DAG |
| `build/om4d stats <slab>` | Report node/edge/hyperedge/kind/relation/epistemic/necessity counts, holonomy totals, CRCs, and parity digest |
| `build/om4d find <slab> <query>` | Case-insensitive substring search across slug, title, and source provenance |
| `build/om4d cone <slab> <id_or_slug>` | Compute forward and backward causal lightcone closures plus direct relational edges |
| `build/om4d holonomy <slab>` | Enumerate direct contradiction/interference edges and nonzero `Z_4` holonomy loops tagged `INVESTIGATION_CANDIDATE` |
| `build/om4d path <slab> <src> <dst>` | Shortest directed logic chain between two nodes |
| `build/om4d impact <slab> <id_or_slug>` | Forward causal impact cascade, active supersede terminal tip, tension hits, and unlocks |
| `build/om4d export-om <slab> <out_unit.om>` | Emit a deterministic Pure-OM-2 self-verifying graph unit |
| `build/om4d export-json <slab>` | Emit a JSON snapshot of nodes, edges, hyperedges, epistemic metadata, and separated holonomy stats |

## License

Licensed under Apache-2.0 WITH LLVM-exception. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
