# Tracing proof terms and weight replays in Mind4D

The two M13 copies each preserved all 3,138 frozen hits across 8,192 labels in selection. Both lost individual hits on later passages. **Both transfer decisions are rejections.** The explorer keeps both local results, both original regressions and both rejections. No model was installed.

## Read the gap report

The three arrays in `/api/gaps` answer different questions. `crystallization_queue` lists original regressions without a matching local result. `local_replays` shows local retests of the exact route with lower cross-entropy (CE) on every selection window and an external individual check. `transfer_rejections` shows the separate decision on later passages. An empty first array gives no permission to deploy. The evidence is fixed to the identified receipts. A successor needs its own validated evidence.

| Target at quarter blend | Original CE change | Local CE change | Retained on target | New hits on target | New hits across selection | Frozen hits lost / gained on later passages |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `01_physics_ym_council7_w025` | +0.026980 | -0.000959 | 59/59 | 0 | 4 | 5 / 6 |
| `02_math_nt_primary_w025` | +0.003199 | -0.000618 | 81/81 | 0 | 5 | 13 / 13 |

CE is the change from frozen in nats per label on each named target. There were 32 selection windows and 212 additional disjoint blocks with 54,272 labels and 29,175 frozen hits. The sources are two files from Principia at `049c1a96eb7188500604d7dac7347e8e7f05ce4b`. Checkpoint exposure is unknown. Treat these as development data. The old math fallback preserved the total on its target while swapping 12 successes for 12 other successes. The external breaker rejected it. In Loom, `tests/test_m13_queue.sh --proposal DIR` requires the union of frozen and parent successes and lower CE against both, starting with the suffix.

The M9 transcript preserves both 6/6 individual results and the dependency on Cycle 1. Its two rejected attempts are part of the six historical archive entries. One other entry belongs to Loom M8 and three belong to Artisan. The 21 milestone records span ten OM milestones and eleven Artisan milestones. Keep the transfer decisions separate from this historical archive.

## Paper provenance

The 593-paper graph retains `paper:ym-volume-25136494` and resolves it to the local OMSC01 volume for DOI `10.5281/zenodo.25136494`. Principia at `5279e5fbe8d0668412964a0db42d4964be073a1a` registers `paper597_ym_volume` and stores the 672 bytes as `paper/ym_volume.omp`. Its SHA-256 is `70203b16a17869489070cb60cfa77e70f78263b5294f28ef7637f24a89eb33ca`, root `0xda3af53bf31c55b1`, x0 `0x7da50fca8faee0d9`. This checks provenance only. The M11 release capsule linked to paper 1 is a different object pinned to Loom `e1a58d1feee9be4ca35994f1d40ce3facdcaef63`.

The 593-paper weave and the 605-entry Principia registry at `a6703f7d` have different denominators. On the earlier graph at `a67ef14`, 839 citation edges touched 303 papers and 290 papers had none. The [Principia audit](NODE925-PILLAR-AUDIT-20261213-RECEIPT.md) at `9ef1a33` removed six links caused by self-numbering typos in captions. At that revision 833 verified TeX citation edges touch 295 papers and **298 have no verified TeX citation**. The M13 supplement preserves the audited set. It closes the one external volume gap.

## Direct proof dependencies

Pattern 2B exposes six links and one grouping hyperedge. The producer suites inspect elaborated Lean 4 proof bodies. The graph check binds the consumer, provider and hash of the exact list of direct references. A shared method or an import with an unused declaration does not meet that test.

| Graph route | Consumer | Referenced declaration |
| --- | --- | --- |
| Paper 588 to Conductor | `WeightMargins.solved_row` | `Astra.gap` |
| Cortex M1 to Conductor | `WeightMargins.restore_slice` | `cpatch_rollback_involution` |
| Paper 64 to Loom | `LoomWeightBridges.welch_for_loom` | `IntegerWelchSuperpositionLaw.welch_off_diag_sum_bound` |
| Paper 300 to Loom | `LoomWeightBridges.q28_residue_gate` | `OmegaRnsFp64OnBf16Hmma.crt_signed_unique_list` |
| Paper 588 to Loom | `LoomWeightBridges.two_key_crystal` | `Astra.silence` |
| Conductor to Loom | `LoomWeightBridges.two_key_crystal` | `WeightMargins.solved_row` |

Conductor `3d73e43e2443d7a644edde1d3d12c4c39ad3654c` records 12 references in `docs/evidence/weight-margin-links.txt`. Loom `5ab461b13932b1a4b104f84e0caf0a0973d691f6` records 14 in `receipts/M13_PROOF_LINKS.txt`. These include the row 1178 specialization, the co-trigger safety lemma and the 17-modulus pairwise check. The theorems concern conditional score, rollback and integer models. They give no accuracy guarantee for a floating-point weight edit. The producer checks reject unrelated references.

## Integrity and controls

Starting from the audited 976-node OM4D01 snapshot with SHA-256 `12b32e8c30006cd21106bad02afd2f9cedb3dcaaa8a2eba7258af086b3ceaf49`, ingestion used ancestry, Principia, M13, the OM program and Artisan in order. For the private graph, the historical M13 prefix came before the OM program, the private Chronicle followed Artisan, and the replay supplement came last to preserve every existing ID. Repeating the ingestion added nothing. The private input stays local.

| Staged graph | Nodes | Edges | Hyperedges | SHA-256 |
| --- | ---: | ---: | ---: | --- |
| Repository overlays | 1,089 | 2,926 | 14 | `e443c9338c8b2b7e76ab52239c64849d3aa9bfa5ca7e4ab9e3021c248b47485f` |
| Federated input at `9ef1a33` | 1,242 | 3,129 | 35 | `7e9be2914856063241a989db2dd99c2fbdbfc035547684d0cd6d8d5b07f56273` |
| Federated with supplement | 1,249 | 3,137 | 35 | `a355d342cfd9468cd302759a0d39925f3a08432aaa2f1de5aebf812f83d82fb9` |

Both Linux builds passed the 44 isolated HTTP probes. Stripping the supplement reopens both regressions and the volume gap. Altering the route, CE, retained count, guard, hash or evidence class invalidates the affected result. Both graph configurations passed 131 UI checks on each build. The tests independently reconstruct the paper IDs covered by citation edges. They reject a stale edge count, a mismatched slug and a repeated ID. Both earlier snapshots also passed. The federated stage passed all 14 Artisan checks and eight Principia anchor checks. Chrome exercised 11 patterns, 31 conflict rows, 289 ordered loops, 35 groups, read-only overrides and the collider. The isolated core, OM4D02, sync, mock triage, apply, droid API and watch suites passed 43, 42, 12, 9, 10, 19 and 10 checks respectively.

Strict Inspector returned CLEAN with zero call cycles for the two changed OM-2 units. The server source SHA-256 is `74e7baca6fd9d636ffd8d2e26a0e8cd7806813734997723fe9b265a82d4ab45e`. The prompt source SHA-256 is `bad8e940ec7300d1069ba2743d64217fd6cf458ea733fbbf9614b5d615eacb5e`.

| Target | Compiler SHA-256 | HTTP binary SHA-256 | Prompt generator SHA-256 |
| --- | --- | --- | --- |
| Repository AArch64 Linux | `6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173` | `23c38b9836a18a75188bace459592705288d3dfc679f181a8d121fb31a1059b5` | `614bd0085af8db2b3edd4634bc1a2fb84462b0b4dbee8665091a404be56cee2f` |
| Harness AArch64 Linux | `34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3` | `ecf28b92becb470ba48b813e82aff3f438d6fcec2fd868b4bc72e60df8e65ea3` | `777f61c18aeda8396a568cab9b7f1e33778347217d48e7a41b7b5f66cbc64c76` |
| Apple Silicon, ad-hoc signed | `31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72` | Unsupported fstat, exit 25 | `9ba38c9aa64fb185c6a0f85a11df3482f5378e56cb080b96775236a9470da64c` |

The three generators returned 0 and matched the 8,361-byte embedded block with SHA-256 `1cb39b49534596db4fd171b122dd2a48cf985474f3eab295a714de7a0b0b5151`. An injected raw opening angle in the radar task failed with exit 65. The native Evidentia kernel checked the same three Boolean prompt-selection laws as before. Lean checked all three with no axioms. Replacing conjunction with disjunction failed both veto properties and native verification returned 76. These laws cover action selection only.

- Prompt model `sorry_count: 0`, `native_decide_count: 0`, `axioms: []`.
- `broken_model_controls` replaced the action condition as above. `refuted: true`.

## Reproduce

Build the CLI and server with the README commands. Use sibling Git repositories with the pinned objects or set `CONDUCTOR_REPO`, `LOOM_REPO` and `PRINCIPIA_REPO`. Set `YM_CAPSULE` for the optional byte comparison to a separately generated local file. The HTTP probes start their own temporary server. The final three UI commands use a populated test server selected by `OM4D_URL`.

```sh
timeout --kill-after=10s 120s "$HOME/omega-mv/seed/out/omc" <om/agent_prompts.om >build/agent-prompts
chmod +x build/agent-prompts
bash tests/test_weight_links.sh
bash tests/test_weight_replays.sh
sha256sum -c docs/evidence/SHA256SUMS.txt
sha256sum -c docs/evidence/agent-prompts/SHA256SUMS.txt
sh tests/test_patterns_ui.sh
sh tests/test_principia_anchors.sh
node tests/test_agent_prompts.cjs
node tests/test_collider.cjs
```
