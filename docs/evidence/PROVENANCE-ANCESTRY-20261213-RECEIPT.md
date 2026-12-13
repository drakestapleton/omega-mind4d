# OM4D02 Provenance Hardening & Weight-Surgery Ancestry Receipt (2026-12-13)

**Verdict:** `PASS`
**Execution Scope:** `CPU_ONLY` (Pure Seeded OM-2 shard validation, `OM4D01`/`OM4D02` rebuild + lossless migration + unified `ingest2`, positive & negative control suites, Lean 4 kernel proof check, UI pattern smoke test, and live `127.0.0.1:18140` refresh)
**Effect:** `100% (7 of 7 plan deliverables verified on live OM4D02 slab and :18140)`
**Date (UTC):** `2026-12-13`
**Repository:** `/home/drakestapleton/workspace/omega-mind4d`

## What This Unlocks

Your live `127.0.0.1:18140` 4D knowledge manifold now separates verified paper citations and formal code/proof dependencies from thematic catalog bridges, so Pattern 2 no longer stitches unrelated tracks into a synthetic 18-step backbone. Instead, Pattern 2 renders strictly from live verified `citation` and `code-proof` causal edges (surfacing the 12-step citation-verified 4D `SU(3)` Yang-Mills spine `#570 -> ... -> #582 -> DISC-010 -> #589` with `0` thematic edges), while a new live Pattern 2B (`weight-surgery-ancestry`) maps Principia ancestors (`#1`, `#64`, `#300`, `#588`) into Cortex M1, `omega-conductor` (`a484cef`, 87 Lean 4 decls), and `omega-loom` (`v1.0.0` `e1a58d1`, 227 Lean 4 decls + 36 Evidentia dual-verified), backed by `3` explicit `|S| >= 3` `OM4D02` hyperedges.

---

## 1. Before vs After Live `127.0.0.1:18140` & Slab Metrics

| Metric | Before (`89d82cf`) | After (Provenance + Ancestry Hardening) | Delta |
|---|---:|---:|---:|
| Live format / version | `OM4D02` (`v2`, `pid=972395`) | `OM4D02` (`v2`, `pid=1483972`) | Refreshed |
| `crc_ok` (`/health`) | `true` | `true` | `PASS` |
| `node_count` | `966` | `978` | `+12` (`+4` OM4D01 + `8` OM4D02) |
| `edge_count` | `1,274` | `1,308` | `+34` (`+16` OM4D01 + `18` OM4D02) |
| `hyperedge_count` (`|S| >= 3`) | `0` | `3` | `+3` |
| `causal_edges` | `883` | `867` | `-16` (thematic `depends-on` downgraded to `supports`) |
| `tension_edges` (`contradicts + interferes-with`) | `33` (`23 + 10`) | `33` (`23 + 10`) | `0` |
| `holonomy_loops` (`INVESTIGATION_CANDIDATE`) | `209` (`10 + 46 + 153`) | `215` (`10 + 46 + 159`) | `+6` (`validated_contradiction=false`) |
| Edge provenance basis tags | Untagged | `25` `citation`, `83` `code-proof`, `45` `thematic` | Explicitly split |
| Pattern 2 live spine | Synthetic 18-step (hardcoded prose) | Verified 12-step (`#570 -> #589`, `0` thematic edges) | 100% dynamic |
| `hdr_crc` / `pay_crc` (`data/mindmap.om4d`) | `4218cbae` / `6b5163c7` | `9e49464f` / `5d77658b` | Verified fail-closed |
| `hdr_crc` / `pay_crc` (`data/mindmap.om4d2`) | `fb0ced55` / `db6a3af1` | `347c7360` / `216f76a9` | Verified fail-closed |
| `hol_fnv` / `parity_fnv` (`export-om` bit-exact) | `053258ef0362758e` / `66467213c1c4a22a` | `bda9d2c25b62a30f` / `35b651fab9f630ce` | Exact `OM4D02`=`export-om` |

---

## 2. Changes Applied

1. **Citation vs Thematic Split (`shards/edges_principia.tsv`, `shards/edges_m1_cortex.tsv`, `spec/OM4D02.md`):**
   - Verified every paper-to-paper edge against actual `.tex` citations in `omega-principia/paper/`: retained strict `depends-on`/`supersedes`/`contradicts` with `basis=citation|` on verified links (and added missing verified citations `paper1->paper11`, `paper17->paper20`, `paper57->paper60`, `paper58->paper60`).
   - Downgraded non-cited thematic/catalog bridges (including `paper11->paper20`, `paper20->paper57`, `paper57->paper58->paper59`, `paper61->paper64`, `paper80->paper588`, `paper300->paper588`, `paper586->paper588`, and mindmap conceptual inspirations) to non-causal `supports` with `basis=thematic|`.
   - Tagged all 45 verified Cortex M1 report/Lean edges in `shards/edges_m1_cortex.tsv` with `basis=code-proof|` and the 4 P7 catalog bridges with `basis=thematic|`.
2. **Conductor (`a484cef`) & Loom (`v1.0.0` `e1a58d1`) Integration (`shards/nodes_repos.tsv`, `shards/edges_repos.tsv`, `shards/nodes_today_sessions.tsv`, `shards/edges_today_sessions.tsv`, `shards/nodes_principia.tsv`):**
   - Updated `repo:omega-conductor`, `disc:DISC-20261213-007`, and `receipt:conductor-stepcd-m8` to `a484cef` (`87` Lean 4 decls incl. `Measurement.lean`, `46/66` rival wins vs `7/66` first-token hits, `M7/M8` rejections preserved).
   - Added `repo:omega-mind4d`, `repo:omega-loom` (`v1.0.0` `e1a58d1`), `disc:DISC-20261213-009`, and `receipt:loom-v1-m11`.
3. **Unified `OM4D02` Ancestry Shard (`shards/om4d2_weight_surgery_ancestry.tsv`):**
   - Added `8` milestone/proof nodes (`conductor:rank1-row1178`, `conductor:proofs-lean4`, `conductor:measurement-audit`, `loom:m1-m2-superposition`, `loom:m3-q28-farkas-lean4`, `loom:m8-learned-g-contradicted`, `loom:m10-rank1-crystallize`, `loom:m11-capsule-om4d02`), `12` `basis=code-proof|` edges, `6` `basis=thematic|` methodological ancestor edges, and `3` verified `|S| >= 3` `HYPEREDGE` records (`he:m1-formal-proof-triad`, `he:loom-3geom-mobius-control`, `he:weight-surgery-ancestry-bridge`).
4. **Dynamic UI & Provenance Rendering (`ui/index.html`):**
   - Added `edgeBasis`, `basisMeta`, `isStrictCausalRel`, and `isVerifiedCausalEdge` helpers.
   - Rewrote Pattern 2 (`master-causal-spine`) to trace only verified `citation`/`code-proof` causal edges and generate all titles, waypoints, and badges dynamically with zero hardcoded paper prose.
   - Added Pattern 2B (`weight-surgery-ancestry`) distinguishing solid `CODE-PROOF` bridges (`20` live edges) from dashed `THEMATIC` methodological links (`7` live edges) across `18` nodes.
   - Fixed Pattern 3 Row 3 (`TIMELESS CODE GENERATION`) to `#60 -> #61 -> #65 -> #80` (removing the unrelated `#588` tail) and replaced the stale 18-hop entry in `buildExamplePaths`.

---

## 3. Post-Final-Edit Verification & Negative Controls

- **3-shard repo validator:** `./build/ingest_repos verify ...` -> `INGEST_REPOS_OK nodes=137 edges=259 local_edges=223 cross_shard=36 contradicts=5 supersedes=21 causal_edges=109` (`rc=0`).
- **Full `OM4D01` rebuild + `OM4D02` migrate + `ingest2` + idempotency:**
  - `VERIFY OK nodes=970 edges=1290 str_bytes=367834 hdr_crc=9e49464f pay_crc=5d77658b` (`rc=0`).
  - `VERIFY OK nodes=978 edges=1308 hyperedges=3 str_bytes=373313 version=2 hdr_crc=347c7360 pay_crc=216f76a9` (`rc=0`).
  - Re-`ingest2` idempotency: `added_nodes=0 skipped_nodes=8 edges=1308 added_edges=0 skipped_edges=18 hyperedges=3 added_hyperedges=0 skipped_hyperedges=3` (identical SHA-256 `84124e3e7ee5aca4695dd95ba814dcccc53f1125807bc9c3f9cee442af287f55`).
- **Standalone `export-om` Pure-OM-2 parity:** `omega-inspector scan --strict` `CLEAN` (`rc=0`, `reg_over=0`, `decl_after_fn=0`, `call_cycles=0`); compiled via `omc` (`6ac2b1e7`) -> `OM4D01_UNIT PASS nodes=978 edges=1308 causal=867 tension=33 nz_c2=10 nz_c3=46 nz_c4=159 hol_fnv=bda9d2c25b62a30f parity_fnv=35b651fab9f630ce` (`rc=0`).
- **Full-slab negative controls on `data/mindmap.om4d2`:**
  - 1-bit flip at offset `100` -> refused (`rc=65`).
  - Backward causal `depends-on` edge -> refused (`rc=67`).
  - Epistemic non-promotion (`FORMALLY_PROVED` with `z_evid=2`) -> refused (`rc=73`).
  - Under-arity `|S|=2` hyperedge -> refused (`rc=74`).
- **Automated positive + negative control suites:**
  - `sh tests/test_core.sh` -> `SUMMARY: pass=43 fail=0` (`rc=0`).
  - `sh tests/test_om4d02.sh` -> `OM4D02_SUMMARY: pass=39 fail=0` (`rc=0`, including Lean 4.36.0 `proofs/Mind4DLaw.lean` `-DwarningAsError=true`, `sorry_count: 0`, `native_decide_count: 0`, `axioms: [propext, Classical.choice, Quot.sound]`, `broken_model_controls: 11` `neg_ctrl_*` counterexamples refuted, and zero `https?://` check on `ui/index.html`).
- **Live `:18140` HTTP & UI smoke checks (`pid=1483972`):**
  - `GET /health` HTTP `200` (`version:2`, `format:"OM4D02"`, `crc_ok:true`, `node_count:978`, `edge_count:1308`, `hyperedge_count:3`, `holonomy_loops:215`).
  - `GET /` HTTP `200` (`UI_CHECKS=PASS`: zero `https?://`, contains `edgeBasis` and `weight-surgery-ancestry`, old hardcoded title removed).
  - `GET /nonexistent` HTTP `404`; `POST /api/graph` HTTP `405`.
  - Live `/api/graph` Pattern 2 & 2B check: `verified_spine_len=12`, `spine_thematic_edges=0`, `ws_nodes=18`, `ws_code_proof_edges=20`, `ws_thematic_edges=7`.
- **Runtime slab SHA-256 (gitignored):**
  - `data/mindmap.om4d`: `c679332d449b45ef5eab7c3717c00ac770557cd2e700fa198221c9122e54c379`
  - `data/mindmap.om4d2`: `84124e3e7ee5aca4695dd95ba814dcccc53f1125807bc9c3f9cee442af287f55`
