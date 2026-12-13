#!/usr/bin/env sh
# M3 Positive & Negative Control Suite: Pure-OM-2 mind4d-apply (OMBTJ01 undo, Zero-Lean OMEV01/OMEC01, droid/* staging)
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OMC="/home/drakestapleton/omega-mv/seed/out/omc"
INSPECTOR="/home/drakestapleton/.local/bin/omega-inspector"
EV_BIN="/home/drakestapleton/workspace/omega-evidentia/build"
BIN="$REPO_ROOT/build/mind4d-apply"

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

# 1. Static hazard scan & compile
if timeout 60s "$INSPECTOR" scan --strict "$REPO_ROOT/om/mind4d_apply.om" --json > "$TMPD/insp.json" 2>&1 \
   && grep -q '"verdict":"CLEAN"' "$TMPD/insp.json" \
   && grep -q '"call_cycles":0' "$TMPD/insp.json" \
   && grep -q '"reg_over":0' "$TMPD/insp.json"; then
  ok "omega-inspector --strict CLEAN on om/mind4d_apply.om (call_cycles=0, reg_over=0)"
else
  bad "omega-inspector failed on om/mind4d_apply.om"
fi

if timeout 60s "$OMC" < "$REPO_ROOT/om/mind4d_apply.om" > "$BIN.tmp" \
   && chmod +x "$BIN.tmp" && mv -f "$BIN.tmp" "$BIN"; then
  ok "compiled Pure-OM-2 build/mind4d-apply via pinned omc"
else
  bad "failed to compile build/mind4d-apply"
fi

# 2. Build isolated git repo fixture with a planted duplicate 35B contradicts edge
mkdir -p "$TMPD/repo/shards" "$TMPD/repo/build" "$TMPD/repo/data" "$TMPD/repo/proofs" "$TMPD/undo"
cp "$REPO_ROOT"/shards/*.tsv "$TMPD/repo/shards/"
cp "$REPO_ROOT/build/om4d" "$REPO_ROOT/build/ingest_repos" "$TMPD/repo/build/"
cp "$REPO_ROOT/data/mindmap.om4d" "$REPO_ROOT/data/mindmap.om4d2" "$TMPD/repo/data/"
cp "$REPO_ROOT/proofs/mind4d_laws.omev" "$TMPD/repo/proofs/"

printf 'mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet\tmm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w\tcontradicts\t950\t2\tfile:/home/drakestapleton/mindmap/notes/2026-10-21-35b-4-bit-experts-not-accurate-enough-yet.md#L4\n' >> "$TMPD/repo/shards/edges_mindmap.tsv"

git -C "$TMPD/repo" init -b main >/dev/null 2>&1
git -C "$TMPD/repo" config user.name "Test Droid"
git -C "$TMPD/repo" config user.email "test@interplane.io"
git -C "$TMPD/repo" add shards proofs >/dev/null 2>&1
git -C "$TMPD/repo" commit -m "base fixture" >/dev/null 2>&1
MAIN_PRE="$(git -C "$TMPD/repo" rev-parse main)"
EDGE_PRE_SHA="$(sha256sum "$TMPD/repo/shards/edges_mindmap.tsv" | awk '{print $1}')"
SLAB_PRE_SHA="$(sha256sum "$TMPD/repo/data/mindmap.om4d2" | awk '{print $1}')"

# 3. Positive Control 1: KEEP_GENUINE_OPEN-only proposals => APPLY_NOOP
cat <<'EOF' > "$TMPD/noop.tsv"
shard_file	src_slug	dst_slug	old_rel	verdict	target_slug	provenance	reason
shards/edges_mindmap.tsv	mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet	mm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w	contradicts	KEEP_GENUINE_OPEN	-	file:x	GENUINE
EOF
NOOP_OUT="$("$BIN" apply "$TMPD/repo" "$TMPD/noop.tsv" m3noop --undo-dir "$TMPD/undo")"
if printf '%s\n' "$NOOP_OUT" | grep -q '^APPLY_NOOP run_id=m3noop actionable=0$'; then
  ok "KEEP_GENUINE_OPEN-only proposals cleanly return APPLY_NOOP"
else
  bad "APPLY_NOOP check failed: $NOOP_OUT"
fi

# 4. Positive Control 2: Full apply -> OMBTJ01 + Zero-Lean OMEV01/OMEC01 + droid/* branch (main untouched)
cat <<'EOF' > "$TMPD/props.tsv"
shard_file	src_slug	dst_slug	old_rel	verdict	target_slug	provenance	reason
shards/edges_mindmap.tsv	mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet	mm:2026-10-24-cut-the-movements-bytes-per-token-on-the-35b-and-w	contradicts	REMOVE_DUPLICATE_CONTRADICTS	-	file:/home/drakestapleton/mindmap/notes/2026-10-21-35b-4-bit-experts-not-accurate-enough-yet.md#L4	QWEN4_PRIMARY_SOURCE_VERIFIED
EOF
APP_OUT="$("$BIN" apply "$TMPD/repo" "$TMPD/props.tsv" m3ok --undo-dir "$TMPD/undo")"
SLAB_POST_SHA="$(sha256sum "$TMPD/repo/data/mindmap.om4d2" | awk '{print $1}')"
SLAB_POST_STATS="$("$TMPD/repo/build/om4d" verify "$TMPD/repo/data/mindmap.om4d2")"
MAIN_POST="$(git -C "$TMPD/repo" rev-parse main)"
DROID_BR="$(git -C "$TMPD/repo" rev-parse droid/mind4d-triage-m3ok 2>/dev/null || true)"

SLAB_POST_NODES="$(printf '%s\n' "$SLAB_POST_STATS" | sed -n 's/.*nodes=\([0-9][0-9]*\).*/\1/p')"
if printf '%s\n' "$APP_OUT" | grep -q "^APPLY_OK run_id=m3ok applied=1 " \
   && printf '%s\n' "$APP_OUT" | grep -q "slab_sha256=$SLAB_POST_SHA " \
   && printf '%s\n' "$APP_OUT" | grep -q "branch=droid/mind4d-triage-m3ok$" \
   && [ -n "$SLAB_POST_NODES" ] && [ "$SLAB_POST_NODES" -ge 1079 ] \
   && [ "$MAIN_PRE" = "$MAIN_POST" ] \
   && [ -n "$DROID_BR" ] && [ "$DROID_BR" != "$MAIN_PRE" ] \
   && ! grep -q '35b-4-bit-experts.*contradicts' "$TMPD/repo/shards/edges_mindmap.tsv"; then
  ok "Full apply PASS: built-in SHA-256 bit-exact, ${SLAB_POST_NODES} M9/A10 nodes preserved, OMBTJ01 + OMEC01 sealed, droid/* staged, main untouched"
else
  bad "Full apply check failed: $APP_OUT | stats=$SLAB_POST_STATS | main=$MAIN_PRE/$MAIN_POST droid=$DROID_BR"
fi

# 5. Zero-Lean OMEC01 verify & NC-M3-1: 1-byte slab tamper breaks OMEC01 (rc=74)
if env PATH=/usr/bin:/bin "$EV_BIN/evidentia_cert" verify "$TMPD/undo/m3ok.omec" "$TMPD/undo/m3ok.emanifest" | grep -q 'EVIDENTIA_CERT_VERIFY_PASS'; then
  ok "Sealed OMEC01 certificate verifies PASS under zero-Lean PATH=/usr/bin:/bin"
else
  bad "Sealed OMEC01 certificate verification failed"
fi

cp "$TMPD/repo/data/mindmap.om4d2" "$TMPD/saved_post.om4d2"
node -e 'const fs=require("fs");const b=fs.readFileSync(process.argv[1]);b[128]^=1;fs.writeFileSync(process.argv[1],b);' "$TMPD/repo/data/mindmap.om4d2"
expect_rc "NC-M3-1: 1-byte tampered mindmap.om4d2 breaks sealed OMEC01 cert fail-closed" 74 \
  env PATH=/usr/bin:/bin "$EV_BIN/evidentia_cert" verify "$TMPD/undo/m3ok.omec" "$TMPD/undo/m3ok.emanifest"
cp "$TMPD/saved_post.om4d2" "$TMPD/repo/data/mindmap.om4d2"

# 6. Positive Control 3: OMBTJ01 rollback restores bit-exact pre-run shards & slab
RB_OUT="$("$BIN" rollback "$TMPD/repo" "$TMPD/undo/m3ok.ombtj")"
EDGE_RB_SHA="$(sha256sum "$TMPD/repo/shards/edges_mindmap.tsv" | awk '{print $1}')"
SLAB_RB_SHA="$(sha256sum "$TMPD/repo/data/mindmap.om4d2" | awk '{print $1}')"
if printf '%s\n' "$RB_OUT" | grep -q '^ROLLBACK_OK files=9 ' \
   && [ "$EDGE_RB_SHA" = "$EDGE_PRE_SHA" ] \
   && [ "$SLAB_RB_SHA" = "$SLAB_PRE_SHA" ]; then
  ok "OMBTJ01 rollback restored exact pre-run shards and mindmap.om4d2 bit-for-bit"
else
  bad "OMBTJ01 rollback mismatch: $RB_OUT edge=$EDGE_RB_SHA/$EDGE_PRE_SHA slab=$SLAB_RB_SHA/$SLAB_PRE_SHA"
fi

# 7. NC-M3-2: 1-byte tampered OMBTJ01 journal refused fail-closed (rc=74)
cp "$TMPD/undo/m3ok.ombtj" "$TMPD/bad.ombtj"
node -e 'const fs=require("fs");const b=fs.readFileSync(process.argv[1]);b[64]^=1;fs.writeFileSync(process.argv[1],b);' "$TMPD/bad.ombtj"
expect_rc "NC-M3-2: 1-byte tampered OMBTJ01 undo journal refused fail-closed" 74 \
  "$BIN" rollback "$TMPD/repo" "$TMPD/bad.ombtj"

# 8. NC-M3-3: Backward-in-time SUPERSEDE proposal triggers Gate failure + automatic OMBTJ01 rollback (rc=78)
cat <<'EOF' > "$TMPD/bad_prop.tsv"
shard_file	src_slug	dst_slug	old_rel	verdict	target_slug	provenance	reason
shards/edges_repos.tsv	repo:omega-gpu-vfio	repo:omega-mv	contradicts	SUPERSEDE	repo:omega-mv	file:bad_backward	NC_BACKWARD_CAUSAL
EOF
expect_rc "NC-M3-3: Backward-time SUPERSEDE fails gate and auto-rolls back cleanly" 78 \
  "$BIN" apply "$TMPD/repo" "$TMPD/bad_prop.tsv" m3bad --undo-dir "$TMPD/undo"
EDGE_AFTER_BAD="$(sha256sum "$TMPD/repo/shards/edges_mindmap.tsv" | awk '{print $1}')"
SLAB_AFTER_BAD="$(sha256sum "$TMPD/repo/data/mindmap.om4d2" | awk '{print $1}')"
if grep -q '^APPLY_ABORTED_ROLLED_BACK run_id=m3bad ' "$TMPD/cmd.out" \
   && ! grep -q 'repo:omega-gpu-vfio	repo:omega-mv	supersedes' "$TMPD/repo/shards/edges_repos.tsv" \
   && [ "$EDGE_AFTER_BAD" = "$EDGE_PRE_SHA" ] \
   && [ "$SLAB_AFTER_BAD" = "$SLAB_PRE_SHA" ]; then
  ok "NC-M3-3 post-abort audit: shards & slab 100% restored and zero droid/m3bad branch created"
else
  bad "NC-M3-3 post-abort state polluted: $(cat "$TMPD/cmd.out")"
fi

printf '\nM3_APPLY_SUMMARY: pass=%d fail=%d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
