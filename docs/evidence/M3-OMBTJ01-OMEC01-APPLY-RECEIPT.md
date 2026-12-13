# M3 Receipt: Pure-OM-2 `mind4d-apply` (`OMBTJ01` Undo, Zero-Lean `OMEC01` Cert & `droid/*` Staging)

**Verdict:** `CPU_ONLY_PASS` (`GPU_NOT_RUN`, `XID_DELTA=0`, `ZERO_LEAN_VERIFIED`)
**Execution Scope:** `CPU_ONLY` (Pure Seeded OM-2 static hazard scan, `omc` compilation, built-in FIPS 180-4 SHA-256 verification, binary `OMBTJ01` undo journal + tamper rejection, zero-Lean `env PATH=/usr/bin:/bin` unforked `evidentia_kernel` + `evidentia_cert` `OMEC01` sealing/verification, isolated `droid/*` git worktree staging, and automatic rollback on gate failure); GPU verdict: `NOT_RUN` (`CPU_ONLY`); `XID_DELTA=0`.
**Effect:** `100% (M3 deliverables built and verified: om/mind4d_apply.om -> 53 KB build/mind4d-apply, 10/10 positive & negative controls CPU_ONLY_PASS)`
**Date (UTC):** `2026-12-13`
**Base Commit:** `001f4a7`
**Repository:** `/home/drakestapleton/workspace/omega-mind4d`
**Unforked Proof Kernel:** `/home/drakestapleton/workspace/omega-evidentia` (`7a69d1e`, `evidentia_kernel` SHA-256 `0e664d3d3f6fd46e84827787ae446e7ca0c2f436aebf121c8f967574a6057cc8`; `OMEV01`/`OMEC01` audit metadata: `sorry_count: 0`, `native_decide_count: 0`, `axioms: []`, `broken-model negative controls: 3 refuted`)
**License:** `Apache-2.0 WITH LLVM-exception` (`LICENSE` SHA-256 `c4cdd93ac70fe25b664c71dff5380032ad3d6b0b4474c43ad4d0edf7c7881fb2`)

## What This Unlocks

Verified triage proposals can now be applied atomically and reversibly in Pure Seeded OM-2 with **zero Lean installed**: before modifying a single shard, `build/mind4d-apply` seals a FNV-64-protected binary `OMBTJ01` undo journal, runs a 7-gate zero-Lean verification gauntlet (`ingest_repos`, `OM4D01 -> OM4D02` idempotent rebuild, `export-om` `omega-inspector --strict CLEAN`, unforked `evidentia_kernel` `19/19` `OMEV01` verify, and unforked `evidentia_cert` 3-axis `OMEC01` cert sealing bound to the exact live `mindmap.om4d2` SHA-256), stages the verified shard diff onto an isolated `droid/mind4d-triage-<run_id>` branch while leaving `main` untouched, and automatically rolls back bit-for-bit if any gate fails.

---

## 1. Deliverables

- [om/mind4d_apply.om](../../om/mind4d_apply.om) -> `build/mind4d-apply` (`53 KB` static AArch64 ELF, built-in Pure-OM-2 FIPS 180-4 SHA-256, `omega-inspector --strict CLEAN`, `functions=63`, `call_cycles=0`, `reg_over=0`, `param_over6=0`, `decl_after_fn=0`).
- [tests/test_m3_apply.sh](../../tests/test_m3_apply.sh): 10-check positive + negative control suite (`M3_APPLY_SUMMARY: pass=10 fail=0`).

---

## 2. Post-Final-Edit Verification & Negative Controls

- `sh tests/test_m3_apply.sh` -> `M3_APPLY_SUMMARY: pass=10 fail=0` (`rc=0`):
  - `KEEP_GENUINE_OPEN`-only proposals cleanly return `APPLY_NOOP`.
  - Full apply on an isolated git repo fixture: built-in Pure-OM-2 SHA-256 matches `sha256sum` bit-for-bit, `OMBTJ01` sealed, unforked `evidentia_cert` `OMEC01` sealed & verified under `env PATH=/usr/bin:/bin`, `droid/mind4d-triage-m3ok` staged, `main` HEAD untouched.
  - `NC-M3-1`: 1-byte tampered `mindmap.om4d2` breaks sealed `OMEC01` cert fail-closed (`rc=74`).
  - `OMBTJ01` rollback restores exact pre-run shards and `mindmap.om4d2` bit-for-bit (`ROLLBACK_OK files=9`).
  - `NC-M3-2`: 1-byte tampered `OMBTJ01` undo journal refused fail-closed (`rc=74`).
  - `NC-M3-3`: Backward-in-time `SUPERSEDE` proposal fails Gate 2 and triggers automatic `OMBTJ01` rollback (`rc=78`, `APPLY_ABORTED_ROLLED_BACK`), leaving shards, slab, and git `main` 100% restored.
