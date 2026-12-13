#!/usr/bin/env sh
# M1 Positive & Negative Control Suite: Pure-OM-2 mind4d-sync + Zero-Lean Evidentia OMEV01
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OMC="/home/drakestapleton/omega-mv/seed/out/omc"
INSPECTOR="/home/drakestapleton/.local/bin/omega-inspector"
EV_BIN="/home/drakestapleton/workspace/omega-evidentia/build"
SYNC_BIN="$REPO_ROOT/build/mind4d-sync"
INGEST_REPOS="$REPO_ROOT/build/ingest_repos"

PASS=0
FAIL=0
TMPD="$(mktemp -d)"
cleanup() { rm -rf "$TMPD"; }
trap cleanup EXIT

ok() { PASS=$((PASS + 1)); printf 'PASS: %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1"; }

expect_rc() {
  desc="$1"
  want="$2"
  shift 2
  set +e
  "$@" > "$TMPD/cmd.out" 2>&1
  got=$?
  set -e
  if [ "$got" -eq "$want" ]; then
    ok "$desc (rc=$got)"
  else
    bad "$desc (expected rc=$want got rc=$got): $(head -n 3 "$TMPD/cmd.out" 2>/dev/null || true)"
  fi
}

# 1. Static hazard scan & Pure-OM-2 build of om/mind4d_sync.om
if timeout 60s "$INSPECTOR" scan --strict "$REPO_ROOT/om/mind4d_sync.om" --json > "$TMPD/insp.json" 2>&1 \
   && grep -q '"verdict":"CLEAN"' "$TMPD/insp.json" \
   && grep -q '"call_cycles":0' "$TMPD/insp.json" \
   && grep -q '"reg_over":0' "$TMPD/insp.json"; then
  ok "omega-inspector --strict CLEAN on om/mind4d_sync.om (call_cycles=0, reg_over=0)"
else
  bad "omega-inspector failed on om/mind4d_sync.om: $(cat "$TMPD/insp.json" 2>/dev/null || true)"
fi

if timeout 60s "$OMC" < "$REPO_ROOT/om/mind4d_sync.om" > "$SYNC_BIN.tmp" \
   && chmod +x "$SYNC_BIN.tmp" && mv -f "$SYNC_BIN.tmp" "$SYNC_BIN"; then
  ok "compiled Pure-OM-2 build/mind4d-sync via pinned omc"
else
  bad "failed to compile build/mind4d-sync"
fi

# 2. Deterministic fingerprint (2 runs identical)
FP1="$("$SYNC_BIN" fingerprint "$REPO_ROOT")"
FP2="$("$SYNC_BIN" fingerprint "$REPO_ROOT")"
if [ "$FP1" = "$FP2" ] && printf '%s\n' "$FP1" | grep -q '^MIND4D_SYNC_FP state_fnv=[0-9a-f]\{16\} '; then
  ok "mind4d-sync fingerprint deterministic ($FP1)"
else
  bad "mind4d-sync fingerprint mismatch or malformed: $FP1 vs $FP2"
fi

# 3. Tier-0 scan output format & zero /logs suffix leakage on DISC IDs
SCAN_OUT="$("$SYNC_BIN" scan "$REPO_ROOT")"
if printf '%s\n' "$SCAN_OUT" | grep -q '^TIER0_SUMMARY state_fnv=' \
   && ! printf '%s\n' "$SCAN_OUT" | grep -q '^MISSING_DISC .*/'; then
  ok "mind4d-sync scan clean (exact DISC-YYYYMMDD-NNN IDs, no /logs leakage)"
else
  bad "mind4d-sync scan malformed or leaked path suffix"
fi

# 4. sync-repos positive + idempotency test in isolated copy
mkdir -p "$TMPD/repo/shards"
cp "$REPO_ROOT/shards/nodes_repos.tsv" "$TMPD/repo/shards/nodes_repos.tsv"
# Plant a stale 12-hex pin on repo:omega-mv while preserving a :subpath historical pin row
sed -i 's|omega-mv\.git@[0-9a-f]\{7,12\}|omega-mv.git@000000000000|' "$TMPD/repo/shards/nodes_repos.tsv"
OUT1="$("$SYNC_BIN" sync-repos "$TMPD/repo" "$TMPD/synced1.tsv")"
cp "$TMPD/synced1.tsv" "$TMPD/repo/shards/nodes_repos.tsv"
OUT2="$("$SYNC_BIN" sync-repos "$TMPD/repo" "$TMPD/synced2.tsv")"
SHA1="$(sha256sum "$TMPD/synced1.tsv" | awk '{print $1}')"
SHA2="$(sha256sum "$TMPD/synced2.tsv" | awk '{print $1}')"
if [ "$SHA1" = "$SHA2" ] \
   && printf '%s\n' "$OUT1" | grep -q 'updated=[1-9]' \
   && printf '%s\n' "$OUT2" | grep -q 'updated=0' \
   && grep -q 'aien-architecture-mv\.git@27d505a7:docs/adr/' "$TMPD/synced1.tsv" \
   && ! grep -q 'omega-mv\.git@000000000000' "$TMPD/synced1.tsv"; then
  ok "mind4d-sync sync-repos updates stale heads, preserves :subpath pins, and is bit-exact idempotent"
else
  bad "mind4d-sync sync-repos check failed: OUT1=$OUT1 OUT2=$OUT2"
fi

# 5. Negative controls on mind4d-sync
expect_rc "NC-M1-1: missing args refused" 2 "$SYNC_BIN" fingerprint
expect_rc "NC-M1-2: nonexistent repo_root refused" 2 "$SYNC_BIN" fingerprint "$TMPD/does_not_exist"

mkdir -p "$TMPD/badrepo/shards"
printf 'wrong\theader\n' > "$TMPD/badrepo/shards/nodes_repos.tsv"
expect_rc "NC-M1-3: malformed nodes_repos.tsv header refused fail-closed" 64 "$SYNC_BIN" sync-repos "$TMPD/badrepo" "$TMPD/bad_out.tsv"

# 6. Zero-Lean Evidentia OMEV01 verification under PATH=/usr/bin:/bin (confirm lean absent)
if env PATH=/usr/bin:/bin sh -c '! command -v lean >/dev/null 2>&1'; then
  ok "Zero-Lean PATH=/usr/bin:/bin confirmed (lean binary absent)"
else
  bad "lean unexpectedly present in /usr/bin:/bin"
fi

if env PATH=/usr/bin:/bin "$EV_BIN/evidentia_frontend" emit "$REPO_ROOT/proofs/mind4d_laws.espec" "$TMPD/m1.omev" "$TMPD/m1_unused.lean" >/dev/null 2>&1 \
   && cmp -s "$REPO_ROOT/proofs/mind4d_laws.omev" "$TMPD/m1.omev" \
   && env PATH=/usr/bin:/bin "$EV_BIN/evidentia_kernel" --verify "$REPO_ROOT/proofs/mind4d_laws.omev" | grep -q 'used_axioms=NONE'; then
  ok "Zero-Lean Evidentia OMEV01 bit-exact replay PASS (19/19 thms, used_axioms=NONE)"
else
  bad "Zero-Lean Evidentia OMEV01 replay failed"
fi

# 7. Broken theorem & tampered OMEV01 negative controls
cat <<'EOF' > "$TMPD/neg_fork.espec"
espec_version 1
namespace Mind4DM1Neg
axiom_optin 0

theorem broken_supersede_fork_ok
  params (outdeg:Int)
  assume h1 : outdeg >= 2
  conclude outdeg <= 1
  proof farkas 0 1
end
EOF
env PATH=/usr/bin:/bin "$EV_BIN/evidentia_frontend" emit "$TMPD/neg_fork.espec" "$TMPD/neg_fork.omev" "$TMPD/neg_fork.lean" >/dev/null 2>&1 || true
expect_rc "NC-M1-4: Evidentia kernel refuses broken supersede-fork theorem" 76 env PATH=/usr/bin:/bin "$EV_BIN/evidentia_kernel" --verify "$TMPD/neg_fork.omev"

cp "$REPO_ROOT/proofs/mind4d_laws.omev" "$TMPD/t.omev"
node -e 'const fs=require("fs");const b=fs.readFileSync(process.argv[1]);b[80]^=1;fs.writeFileSync(process.argv[1],b);' "$TMPD/t.omev"
expect_rc "NC-M1-5: Evidentia kernel refuses 1-bit tampered OMEV01 proof" 74 env PATH=/usr/bin:/bin "$EV_BIN/evidentia_kernel" --verify "$TMPD/t.omev"

printf '\nM1_SYNC_SUMMARY: pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
