# OM4D02 Active Z_4 Hub Collapse (3 Primary Hubs -> 86.2% Loop Reduction) Receipt

**Verdict:** `CPU_ONLY_PASS` (`GPU_NOT_RUN`, `XID_DELTA=0`)
**Execution Scope:** `CPU_ONLY` (Pure Seeded OM-2 shard validation, `OM4D01`/`OM4D02` rebuild + lossless migration + unified `ingest2`, standalone `export-om` parity, full-slab negative controls, Lean 4.36.0 kernel proof check, live `127.0.0.1:18140` HTTP refresh, and headless UI pattern verification); GPU verdict: `NOT_RUN` (`CPU_ONLY`); `XID_DELTA=0`.
**Effect:** `100% (3 of 3 primary active Z_4 hubs resolved; active open Z_4 loops collapsed 65 -> 9, -86.2%, exceeding the 75% target)`
**Date (UTC):** `2026-12-13`
**Base Commit:** `bcfc44f`
**Repository:** `/home/drakestapleton/workspace/omega-mind4d`
**License:** `Apache-2.0 WITH LLVM-exception` (`LICENSE` SHA-256 `c4cdd93ac70fe25b664c71dff5380032ad3d6b0b4474c43ad4d0edf7c7881fb2`)

## What This Unlocks

Instead of sifting through 65 open `Z_4` investigation loops driven by already-retired GPU toolchains, duplicate mindmap contradiction tags, and an already-recovered Cortex M1 weight-edit regime, your live `127.0.0.1:18140` observatory now shows only **9 active open `Z_4` tension loops across 2 hubs**, both of which are intentional standing Principia pause/hold policies (`principia:paused-67-69` with 7 loops and `principia:pillar-foundations` / `DISC-20261212-001` with 2 loops). Zero historical records were erased: every retired tension remains auditable under `SUPERSEDED_HISTORY`.

---

## 1. Before vs After Live `127.0.0.1:18140` Metrics

| Metric | Before (`bcfc44f`) | After (This Landing) | Delta |
|---|---:|---:|---:|
| Active open `Z_4` loops (`ACTIVE_OPEN_TENSION`) | `65` | `9` | `-56` (`-86.2%`) |
| Active non-superseded tension edges | `19` | `8` | `-11` (`-57.9%`) |
| Pattern 1 active hitting-set hubs | `7` | `2` | `-5` (`omega-mv`, `35B 4-bit`, `m1-xor`, `CUDApp`, `cuda-crack` cleared) |
| Superseded historical loops (`SUPERSEDED_HISTORY`) | `65` | `111` | `+46` (history preserved) |
| Pure `supersedes` evolution loops (`gauge=1`) | `122` | `166` | `+44` |
| Other holonomy loops | `0` | `0` | `0` |
| Total `OM4D02` nodes / edges / hyperedges | `1,008 / 2,738 / 12` | `1,009 / 2,745 / 12` | `+1 / +7 / 0` |
| `hdr_crc` / `pay_crc` (`data/mindmap.om4d2`) | `eea01277 / 7765b2fd` | `fefbb678 / cb810389` | Verified fail-closed |
| `hol_fnv` / `parity_fnv` (`export-om` bit-exact) | `f97789a96c04a5a9 / 1cad866b1c2b1a95` | `f11a4f3c847bc9e5 / 2cc7474a1f4c56cc` | Bit-exact match |
| Pattern 5 live `pillarLeafMap` counts (Comb / NT / HEC) | `0 / 0 / 0` (regression from `711e4ca`) | `112 / 63 / 48` | Fixed |

---

## 2. Primary-Source Resolution of the 3 Active Hubs

1. **Hub 1: `repo:omega-mv` (+23 active loops, cascading to `repo:CUDApp` +5 and `repo:cuda-crack` +2 = 30 loops collapsed):**
   - Added verified receipt `receipt:omega-mv-pure-om-gpu-m12` (`t=1000`, `omega-mv@1bbeafc7f`, `Zenodo 25147237`, `24/24` Lean 4, `CUDApp#212` `cudapp.lock` fix, CUDA++ retirement) and updated `repo:omega-mv` head to `1bbeafc7f51c`.
   - Wired causal `supersedes` edges (`t_src < t_dst`, history preserved): `repo:CUDApp -> receipt:omega-mv-pure-om-gpu-m12` (CUDA++ retired), `drift:cudapp-lock -> receipt:omega-mv-pure-om-gpu-m12` (`CUDApp#109`/`#212` fixed), `repo:physics-mv -> receipt:omega-mv-pure-om-gpu-m12` (`STACK.tsv#L79` `CONVERTED_PURE_OM`), `mm:2026-11-11-next-generation-gpu-accelerated-radicle-node-via-o -> receipt:omega-mv-pure-om-gpu-m12`, and `repo:omega-gpu-driver -> repo:omega-gpu-vfio` (`t=85 -> t=98`, `fc62773` VFIO driver supersedes QEMU-only W0).
   - Corrected misclassified `mm:2026-11-11-next-generation-gpu-accelerated-radicle-node-via-o -> adr:0042` from `contradicts` to `supports` (source line 12 explicitly adopts ADR 0042 ownership).
2. **Hub 2: `mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet` (+14 active loops collapsed):**
   - Removed the 2 duplicate erroneous `contradicts` edges to `mm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w` and `mm:2026-10-24-the-spark-shaped-model-one-bus-shaped-serving-mode` while preserving both existing `depends-on` edges (`shards/edges_mindmap.tsv#L118-L119`).
   - Verified directly against both 2026-10-24 source notes: `cut-the-movements` explicitly incorporates the 2026-10-21 W4 failure in its `## Correction` section (promoting `lm_head BF16 -> FP8` first), and `spark-shaped-model` explicitly requires trained-in QAT 4-bit *because* 2026-10-21 disproved post-hoc 4-bit rounding.
3. **Hub 3: `cortex:m1-xor-interference` (+12 active loops collapsed):**
   - Corrected causal-mechanism edges `cortex:m1-ret-prefix-cotrig -> cortex:m1-xor-interference` (`trigger.md#L5`) and `cortex:m1-head-pairs-relu -> cortex:m1-xor-interference` (`heads.md#L7`) from `interferes-with` to `supports` (both mechanisms produce the spike rather than conflicting with it).
   - Wired `cortex:m1-xor-interference -> cortex:m1-tp-rv50` `supersedes` (`t=1230 -> t=1245`, `tp_rv50.log#L16`: `0 Flips` `PASS_SAFE` across `1,183` `p1_c5` + `4,600` `prac_p2_all` contexts, `4/4 RNS`, matching existing `m1-ts-edit -> m1-tp-rv50` and `m1-p1-rr1 -> m1-tp-rv50`), while keeping the historical `cortex:m1-xor-interference -> cortex:m1-c5-scalar-ops` `interferes-with` edge intact for audit.
4. **UI `pillarLeafMap` Regression Fix (`ui/index.html`) & Dynamic Pattern Assertions (`tests/test_patterns_ui.sh`):**
   - Excluded `strand:*` Principia-Loom weave edges when classifying pillar leaf papers in `computeGraphIntelligence()`, restoring live Pattern 5 counts (`112/63/48`) and pillar folding after `711e4ca`.
   - Updated `tests/test_patterns_ui.sh` live assertions to verify exact `9` active loops / `8` active edges and confirm all 3 collapsed hubs exited the live hitting set.

---

## 3. Post-Final-Edit Verification & Negative Controls

- **3-shard repo validator:** `./build/ingest_repos verify ...` -> `INGEST_REPOS_OK nodes=138 edges=266 local_edges=229 cross_shard=37 contradicts=5 supersedes=25 causal_edges=115` (`rc=0`).
- **Full `OM4D01` rebuild + `OM4D02` migrate + `ingest2` + idempotency:**
  - `OM4D01`: `VERIFY OK nodes=974 edges=1300 str_bytes=369718 hdr_crc=50866862 pay_crc=d949258d` (`rc=0`, SHA-256 `610982d33a45cacc6f27dad33cab388e5f937646fa6589c7ddbb23ed3ac3d070`).
  - `OM4D02`: `VERIFY OK nodes=1009 edges=2745 hyperedges=12 str_bytes=487831 version=2 hdr_crc=fefbb678 pay_crc=cb810389` (`rc=0`, idempotent SHA-256 `2da473d5231029e46d4a34473d57683b18f90758d698df2ebcaa08e377830d1f`).
- **Standalone `export-om` Pure-OM-2 parity:** `omega-inspector scan --strict` `CLEAN` (`rc=0`, `reg_over=0`, `decl_after_fn=0`, `call_cycles=0`); compiled via pinned `omc` -> `OM4D01_UNIT PASS nodes=1009 edges=2745 causal=1688 tension=28 nz_c2=10 nz_c3=57 nz_c4=219 hol_fnv=f11a4f3c847bc9e5 parity_fnv=2cc7474a1f4c56cc` (`rc=0`).
- **Full-slab negative controls on `data/mindmap.om4d2`:** 1-bit flip at offset `100` refused (`rc=65`); backward causal `depends-on` edge refused (`rc=67`); epistemic non-promotion (`FORMALLY_PROVED` with `z_evid=2`) refused (`rc=73`); under-arity `|S|=2` hyperedge refused (`rc=74`).
- **Positive + negative control suites:**
  - `sh tests/test_core.sh` -> `SUMMARY: pass=43 fail=0` (`rc=0`).
  - `sh tests/test_om4d02.sh` -> `OM4D02_SUMMARY: pass=39 fail=0` (`rc=0`, including Lean 4.36.0 `proofs/Mind4DLaw.lean` `-DwarningAsError=true`, `sorry_count: 0`, `native_decide_count: 0`, `axioms: [propext, Classical.choice, Quot.sound]`, `broken_model_controls: 11` refuted).
  - `sh tests/test_patterns_ui.sh` -> `SUMMARY: PASS=55 FAIL=0` / `ALL CHECKS PASSED (curl=4, node runner ok)` (`rc=0`), including `NC1..NC5`, `REG1`, `REG2`, and `LIVE_18140_MATCHES_DISK=true`.
- **Live `:18140` HTTP checks (`pid=3165283`):** `GET /health` HTTP `200`, `GET /` HTTP `200`, `GET /nonexistent` HTTP `404`, `POST /api/graph` HTTP `405`.
