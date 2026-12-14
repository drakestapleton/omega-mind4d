# omega-mind4d (`OM4D01` / `OM4D02`)

`omega-mind4d` turns scattered notes, papers, repositories, mechanistic circuits, Loom strand shards, and daily session logs into a single verifiable 4D knowledge graph where every causal dependency respects time, higher-order `|S| >= 3` interactions stay explicit hyperedges, epistemic states stay strictly separated from claim dispositions, and nonzero discrete `Z_4` gauge holonomy loops surface as `INVESTIGATION_CANDIDATE` signals rather than automatic contradictions.

Everything in the engine, CLI, local HTTP explorer, and exported self-verifying graph units is written in Pure Seeded Omega (`OM-2`) compiled by `/home/drakestapleton/omega-mv/seed/out/omc` (`6ac2b1e7...`, zero C, zero `gcc`, zero Python).

## Trace a weight edit

Open **Pattern 2B** for the six named proof links and the group that binds them. The graph shows which Lean declaration uses each provider. The formal results cover the stated score and arithmetic models. Experimental claims have their own receipts.

Use `GET /api/gaps` to distinguish `crystallization_queue`, `local_replays` and `transfer_rejections`. The physics and math copies preserved the 3,138 original hits on the 32 selection windows. Both lost hits on later passages, so promotion remains blocked. The graph keeps the original regressions and rejected attempts. The [replay receipt](docs/evidence/WEIGHT-REPLAYS-20261214-RECEIPT.md) gives the exact counts, imported lemmas, Yang-Mills capsule and verification commands.

## Copy a task for your agent

In the local explorer on port `18140`, choose a pattern and click **Copy agent prompt** in its brief. For a single conflict, open **Conflicts**, search by slug, metric, `#node` or `loop #12`, and copy from the matching row. Nodes, hyperedges, path results, impact reports and Artisan selections have the same controls.

**Preview** shows exactly what will be copied. Select **Investigate only** to request a read-only answer. Historical items and loop candidates always use that mode. Otherwise an eligible prompt asks for an isolated, reversible edit only if the agent confirms a defect. Copying never starts a run. If the browser denies clipboard access, use the selected text and press ⌘C or Ctrl+C.

Prompts include local links and may include private source paths. Paste them into a trusted agent with access to the same projects and explorer. The [verification receipt](docs/evidence/agent-prompts/RECEIPT.md) covers rebuilding the prompt text and checking the live controls.

## Investigate one publication

In **Patterns Found**, open **Principia papers and Loom strands**. Pick a paper under **Choose a paper for the agent**. Preview or copy the read-only task, or use **Link to prompt** to open the same version DOI on another visit. Select **Whole catalog** to go back to the comparison. A deep link for the OM4D02 article is `/?pattern=principia-loom-total-weave&paper=25169460`.

The explorer distinguishes a paper outside this graph from one without a strand. A graph link records a mapping. Testing what a model retained requires its own measurements. For a paper whose Zenodo and repository capsules differ, the task asks for independent checks against both identifiers. See the [coverage and replay checks](docs/evidence/publications/RECEIPT.md).

## Run the mathematical collider

Open **Run Collider** from a pattern, a conflict or a three-way record. Use `/?collider=active` for the full consistency check and `/?collider=signs` for a reproducible example of a three-way effect. Compare the active graph with **Evidence** and **All records**. Preview or copy a read-only task from the result. Download the JSON for an exact replay. Prompts and reports can identify private records.

The old short-cycle scan checks two through four steps. A longer walk can still have nonzero sum. The full check shows signed steps, minimum omissions when proved, and which individual omissions would suffice. A nonzero walk is a reason to inspect the sources. The explorer does not delete edges, endorse a claim, or create a deposit.

Use an adjacent checkout of Omega Principia with the OM4D02 reader. On AArch64 Linux, after building the server below, start an instance on an unused port.

```sh
p=../omega-principia
sh "$p/verify_node.sh" --om4d02
cat "$p/src/omsci_om4d02_defs.om" "$p/src/omsci_om4d02_reader.om" "$p/src/omsci_om4d02_collider.om" | "$HOME/canon/omega-mv/seed/out/omc" >build/om4d02
chmod +x build/om4d02
build/om4d-httpd "$PWD/data/mindmap.om4d2" "$PWD/ui/index.html" 18152 "$PWD/build/om4d02" "$p/docs/library.json"
```

The optional fourth argument selects the trusted local program. The server supplies its fixed slab path. With the original three arguments the existing explorer continues to work and `GET /api/discovery` reports that the collider is unavailable. A changed snapshot returns a conflict. Both APIs return the paired CRC-32C values, and the discovery report also carries the full file SHA-256. See the [checks and replay instructions](docs/evidence/collider/RECEIPT.md).

The optional fifth argument names the trusted local Principia catalog. `GET /api/publications` reads the current file on each request and joins it with the graph on the Zenodo version DOI. The route never contacts Zenodo. Without the file, the graph view remains usable.

## What This Unlocks

- **100% backward-compatible `OM4D02` upgrade:** Existing `OM4D01` binary slabs continue to load, verify CRC-32C, run holonomy, and pass all `43/43` legacy checks untouched, with an explicit verified `om4d migrate` path into `OM4D02`.
- **Six explicit epistemic states orthogonal to claim disposition + 9-class necessity:** Every node, edge, and hyperedge carries one of 6 epistemic states (`FORMALLY_PROVED`, `MEASURED`, `INFERRED`, `HYPOTHESIZED`, `CONTRADICTED`, `UNTESTED`), independent operational and claim dispositions (`SUPPORTED`, `CONTRADICTED`, `INCONCLUSIVE`, `UNRESOLVED`, `ACTIVE`, `CONDITIONAL`, `INVESTIGATION_CANDIDATE`, `QUARANTINED`, `SUPERSEDED`, `REJECTED_ARCHIVE`), and 9-class Computational Necessity metadata (`Essential`, `Redundant`, `Identity`, `Dormant`, `Conditional`, `Cooperative`, `Interfering`, `Reconstructible`, `Unknown`), guarded fail-closed by the epistemic non-promotion gate (`rc=73`).
- **Explicit higher-order hyperedges (`|S| >= 3`):** Mobius strand interactions (`3..64` distinct members) are stored as first-class `HYPEREDGE` records in `OM4D02` slabs and exported in `/api/graph`, never flattened into pairwise edges (`rc=74` on `|S| < 3` or duplicate members).
- **Strict separation of `Z_4` holonomy vs validated contradiction:** Nonzero `Z_4` holonomy cycles (`H(C) != 0 mod 4`) are explicitly tagged `INVESTIGATION_CANDIDATE` (`validated_contradiction=false`), never auto-labeled validated contradictions without a claim-level `contradicts` edge or `CONTRADICTED` receipt.
- **Loom Observatory 4D UI (`ui/index.html`):** Zero-CDN dark glass Canvas with a 4D coordinate scrubber, 6 epistemic state legend/filter chips, all 7 independent observatory view filters (including Hidden / Centered-Logit / Fisher interference geometry selector), explicit hyperedge hub rendering, and a node/edge/hyperedge evidence inspector.
- **Native Pure-OM-2 Evidentia kernel proofs (zero Lean 4):** `proofs/mind4d_laws.espec` compiles to `proofs/mind4d_laws.omev` (`19/19` zero-axiom `OMEV01` theorems verified by unforked Pure-OM-2 `omega-evidentia` under `env PATH=/usr/bin:/bin`) covering causal lightcone partial order, unique active supersede tip, `Z_4` gauge-transform invariance, Castagnoli CRC-32C single-bit tamper detection, `OM4D02` epistemic non-promotion, higher-order Mobius triple non-collapsibility, and holonomy-vs-contradiction separation, sealed into `OMEC01` certificates binding the exact `data/mindmap.om4d2` SHA-256 (`sorry_count: 0`, `native_decide_count: 0`, `axioms: []`, broken-model negative controls `NC-215`/`NC-216` refuted fail-closed).
- **Autonomous Qwen4 `Z_4` Triage & Maintenance Droid (Pure OM-2):** Event-driven `aien-supervise` watch droid (`mind4d-triage-droid`, zero cron, zero new systemd units) runs a Tier-0 0-GPU fingerprint scan first (`mind4d-sync`), wakes the tiered cascade (`:18098` CPU 15.8M -> `:18090` Qwen4 35B, hard-refusing `:18097` TinyStories `rc=77` and deferring on active `BOARD.md` GPU `CLAIM` `rc=75`) only when active open `Z_4` cycle edges exist, applies primary-source-verified fixes behind a binary `OMBTJ01` undo journal + 7-gate zero-Lean Evidentia gauntlet (`mind4d-apply`), stages commits on `droid/mind4d-triage-*` branches (never touching `main`), and exposes clickable Dry Run, Run Qwen4 Triage, and Rollback Last controls in the `:18140` UI.

## Repository Layout

| Path | Role |
|---|---|
| `spec/OM4D01.md` | Canonical `OM4D01` binary slab layout, `Z_4` gauge rules, lightcone invariants, and TSV shard schema |
| `spec/OM4D02.md` | Backward-compatible `OM4D02` binary slab layout, 6 epistemic states, 9-class necessity, `|S|>=3` hyperedges, and non-promotion gate |
| `om/om4d_core.om` | Pure Seeded OM-2 core: CRC-32C, FNV-64, `OM4D01`/`OM4D02` codec, unified `ingest2`, hyperedges, CSR graph, holonomy engine, OM-2/JSON exporters |
| `om/om4d_cli.om` | Pure Seeded OM-2 CLI driver concatenated after `om/om4d_core.om` to produce `build/om4d` |
| `om/om4d_httpd.om` | Pure Seeded OM-2 localhost HTTP explorer server (`build/om4d_httpd`, `build/om4d-httpd`) supporting `OM4D01`, `OM4D02`, and `/api/droid/*` endpoints |
| `om/mind4d_sync.om` | Tier-0 0-GPU state fingerprinter, drift scanner, and repo-head shard synchronizer (`build/mind4d-sync`) |
| `om/mind4d_triage.om` | Tiered `Z_4` hub triage cascade (Tier-0 -> `:18098` CPU -> `:18090` Qwen4, `BOARD.md` GPU guard, `:18097` refusal, Omegese `T-002` telemetry) (`build/mind4d-triage`) |
| `om/mind4d_apply.om` | Fail-closed proposal applier, binary `OMBTJ01` undo journal + rollback, 7-gate zero-Lean `OMEV01`/`OMEC01` gatekeeper, and `droid/*` branch stager (`build/mind4d-apply`) |
| `om/mind4d_watch_droid.om` | Event-driven `aien-supervise` watch droid (`build/mind4d-triage-droid`, `~/.local/bin/mind4d-triage-droid`) with 0-GPU idle polls |
| `ops/aien-supervise/mind4d-triage.svc` | `aien-supervise` service unit (`nice 15`, `restart always`, zero cron, zero new systemd units) |
| `ui/index.html` | Self-contained zero-CDN interactive 4D Canvas + Loom Observatory UI with clickable Qwen4 droid controls |
| `proofs/mind4d_laws.espec` | Native zero-Lean Evidentia specification (`proofs/mind4d_laws.omev`, `19/19` zero-axiom `OMEV01` theorems verified under `PATH=/usr/bin:/bin`) |
| `shards/*.tsv` | Provenance-backed 4D node/edge shards (`basis=citation\|`, `basis=code-proof\|`, `basis=thematic\|`) plus unified `OM4D02` ancestry shards |
| `tests/test_*.sh` | Core and droid suites, UI pattern checks, M13 HTTP controls and direct proof references |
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

# 3. Build the repository ingestion helper. The apply tests need both slab formats in data/.
"$HOME/omega-mv/seed/out/omc" <om/ingest_repos.om >build/ingest_repos
chmod +x build/ingest_repos

# 4. Run the eight positive and negative control suites in a scratch checkout with isolated droid state.
sh tests/test_core.sh
env PATH=/usr/bin:/bin sh tests/test_om4d02.sh
sh tests/test_patterns_ui.sh
sh tests/test_m1_sync.sh
sh tests/test_m2_triage.sh
sh tests/test_m3_apply.sh
sh tests/test_m4_droid_api.sh
sh tests/test_m5_watch_e2e.sh

# 5. Replay the local M13 HTTP controls. Link tests need sibling repositories with the pinned objects.
bash tests/test_weight_replays.sh
"$HOME/omega-mv/seed/out/omc" <om/agent_prompts.om >build/agent-prompts
chmod +x build/agent-prompts
bash tests/test_weight_links.sh
```

For the publication tests use a private loopback instance, Chrome with Playwright, and the same catalog used at startup.

```sh
bash tests/test_publication_api.sh
OM4D_URL=http://127.0.0.1:18152 OM4D_LIBRARY=../omega-principia/docs/library.json node tests/test_publications.cjs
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
