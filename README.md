# omega-mind4d (`OM4D01`)

`omega-mind4d` turns scattered notes, papers, repositories, mechanistic circuits, and daily session logs into a single verifiable 4D knowledge graph where every causal dependency respects time and every hidden contradiction shows up as a nonzero discrete gauge holonomy loop.

Everything in the engine, CLI, local HTTP explorer, and exported self-verifying graph units is written in Pure Seeded Omega (`OM-2`) compiled by `/home/drakestapleton/omega-mv/seed/out/omc` (zero C, zero `gcc`, zero Python).

## What This Unlocks

- **Fail-closed causal consistency:** Backward-time dependencies, superluminal jumps across the 4D lightcone, forked `supersedes` chains, and same-epoch causal cycles are refused before writing to disk.
- **Hidden contradiction discovery (`Z_4` holonomy):** Instead of only listing explicit `contradicts` edges, `om4d holonomy` traverses 2-cycles, triangles (3-cycles), and quads (4-cycles) in `Z_4` to surface structural drift and interference loops that no single edge reveals on its own.
- **Self-verifying Pure-Omega compilation:** `om4d export-om` compiles the entire 4D graph back into a standalone Pure-OM-2 source file (`om2`) that passes `omega-inspector scan --strict`, compiles via `omc`, and recomputes every invariant, holonomy count, and 64-bit FNV-1a parity digest independently.
- **Formal Lean 4.36.0 kernel proofs:** `proofs/Mind4DLaw.lean` verifies the causal lightcone partial order, unique active supersede tip, `Z_4` gauge-transform invariance, topological obstruction theorem, and Castagnoli CRC-32C single-bit tamper detection (`sorry_count: 0`, `native_decide_count: 0`, `axioms: [propext, Classical.choice, Quot.sound]`, `broken_model_controls`: 7 `neg_ctrl_*` counterexamples refuted).

## Repository Layout

| Path | Role |
|---|---|
| `spec/OM4D01.md` | Canonical `OM4D01` binary slab layout, `Z_4` gauge rules, lightcone invariants, and TSV shard schema |
| `om/om4d_core.om` | Pure Seeded OM-2 core: CRC-32C, FNV-64, binary slab codec, TSV ingestor, CSR graph, holonomy engine, OM-2/JSON exporters |
| `om/om4d_cli.om` | Pure Seeded OM-2 CLI driver concatenated after `om/om4d_core.om` to produce `build/om4d` |
| `om/om4d_httpd.om` | Pure Seeded OM-2 localhost HTTP explorer server (`127.0.0.1:18140`) |
| `ui/index.html` | Self-contained zero-CDN interactive 4D Canvas visualizer |
| `proofs/Mind4DLaw.lean` | Standalone Lean 4.36.0 formalization of `OM4D01` laws and broken-model negative controls |
| `shards/*.tsv` | Provenance-backed 4D node and edge shards (mindmap, Principia, M1 Cortex, repos, live Cortex, sessions) |
| `tests/test_core.sh` | POSIX positive + negative control suite (43 checks: magic bytes, CRC tamper, causal refusals, holonomy, `export-om` parity) |
| `docs/evidence/` | Verification receipts and `SHA256SUMS.txt` |

## Build and Verify (`om4d`)

```sh
# 1. Static hazard scan (must return CLEAN, rc=0, reg_over=0, decl_after_fn=0)
timeout 60s ~/.local/bin/omega-inspector scan --strict om/om4d_core.om --json
timeout 60s ~/.local/bin/omega-inspector scan --strict om/om4d_cli.om --json

# 2. Compile Pure Seeded OM-2 static AArch64 ELF binary
mkdir -p build
cat om/om4d_core.om om/om4d_cli.om | /home/drakestapleton/omega-mv/seed/out/omc > build/om4d
chmod +x build/om4d

# 3. Run full positive + negative control suite (43 checks)
sh tests/test_core.sh
```

## CLI Reference (`build/om4d`)

| Command | Purpose |
|---|---|
| `build/om4d init <slab>` | Create an empty CRC-32C protected `OM4D01` binary slab |
| `build/om4d ingest <slab> <n1.tsv> <e1.tsv> [...]` | Idempotently ingest one or more shard pairs (all nodes first, then all edges) |
| `build/om4d add-node <slab> <slug> <kind> <title> <x> <y> <z> <t> <source>` | Append a single node with full bounds and FNV-64 validation |
| `build/om4d add-link <slab> <src> <dst> <rel> <weight> [gauge] <prov>` | Append a single directed edge (refuses lightcone, supersede, or cycle violations) |
| `build/om4d verify <slab>` | Verify framing, header/payload/record CRC-32C, FNV-64 hashes, lightcone, and causal DAG |
| `build/om4d stats <slab>` | Report node/edge/kind/relation counts, holonomy totals, CRCs, and parity digest |
| `build/om4d find <slab> <query>` | Case-insensitive substring search across slug, title, and source provenance |
| `build/om4d cone <slab> <id_or_slug>` | Compute forward and backward causal lightcone closures plus direct relational edges |
| `build/om4d holonomy <slab>` | Enumerate direct tension edges and nonzero-holonomy 2-cycles, triangles, and 4-cycles |
| `build/om4d path <slab> <src> <dst>` | Shortest directed logic chain between two nodes |
| `build/om4d impact <slab> <id_or_slug>` | Forward causal impact cascade, active supersede terminal tip, tension hits, and unlocks |
| `build/om4d export-om <slab> <out_unit.om>` | Emit a deterministic Pure-OM-2 self-verifying graph unit |
| `build/om4d export-json <slab>` | Emit a JSON snapshot of nodes, edges, and summary counts |

## License

Licensed under Apache-2.0 WITH LLVM-exception. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
