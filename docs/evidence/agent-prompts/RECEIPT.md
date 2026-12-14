# OM4D02 agent prompts

The [14 December publication checks](../publications/RECEIPT.md) cover the paper selector, the updated pattern task and the 1,249-node snapshot. They also retest the previous prompt controls.

## Initial snapshot

Verified on 2026-12-13 against base `7b79c57380bf3026dfdf3f555c57bba60f437cdf`. The OM-2 generator emits the fixed instructions. The existing browser UI supplies the selected records and local URLs when the user clicks. Copy and preview require no new service or network request.

## Checks

- Chrome 159 with Playwright 1.57.0 compared the candidate page with the local graph, holonomy and gaps APIs. The graph and gaps agreed on 1,239 nodes and 593 papers. The graph contained 3,024 edges and 35 hyperedges.
- Matched the clipboard to the preview for 11 distinct pattern instructions and 31 conflict rows. The same conflict produced the same prompt from its link, list and source node. Checked the full traversal and edge order for 277 loops and member order for 35 hyperedges. A loop by itself remains an investigation candidate.
- Exercised the read-only override, a rejected node, path reset, what-if impact, measured and unmeasured Artisan tuples, and missing and denied clipboard access. The browser test rejects off-origin requests and non-GET requests. It found no page errors. No agent was invoked.
- The candidate passed 57 pattern UI checks against an isolated copy of the current graph. The OM4D02 engine suite passed 42 checks. The A10 gate passed 14 checks on its 1,079-node fixture. Its fixed node-count assertion failed on the 1,239-node pre-change service. The separate browser test checks current API agreement without pinning a historical count.

## Reproduce

Run from the repository root. Supply the repository's AArch64 Linux compiler as `OMC` and the native Evidentia build directory as `EV`.

```sh
mkdir -p build
omega-inspector scan om/agent_prompts.om --strict --json
"$OMC" <om/agent_prompts.om >build/agent-prompts
chmod +x build/agent-prompts
build/agent-prompts >build/prompts.html
sed -n '/^<div hidden id="agent-prompts">$/,/^<\/div>$/p' ui/index.html | cmp - build/prompts.html
env PATH=/usr/bin:/bin "$EV/evidentia_frontend" emit proofs/agent_prompts.espec build/agent_prompts.omev build/agent_prompts.lean
cmp proofs/agent_prompts.omev build/agent_prompts.omev
env PATH=/usr/bin:/bin "$EV/evidentia_kernel" --verify build/agent_prompts.omev
sha256sum -c docs/evidence/agent-prompts/SHA256SUMS.txt
```

With Chrome and the Playwright package available to Node, run `node tests/test_agent_prompts.cjs` against the explorer on port 18140. Use `OM4D_URL` to select a different local origin. The default test requires the served page to match the checkout byte for byte. With `OM4D_PREVIEW=1` the browser substitutes only the candidate HTML and uses the same live APIs. Run `sh tests/test_patterns_ui.sh` against the served page.

## Native evidence

The generator takes no runtime input. Strict Inspector scans were clean. Each successful build exited 0 and printed the same 7,383 bytes, SHA-256 `0296b11450a939f9d4a590744cb78234b3ba553d7c98537910fe7af4b8f150d0`. The output matched the embedded fragment.

| Target | Compiler SHA-256 | Executable SHA-256 |
| --- | --- | --- |
| Harness AArch64 Linux, omega-mv `6c562dd1f7ab01fd9a2638e74a7330ec4c941ad8` | `34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3` | `418245855264a4613047ed37ef965365a11372e00ce4cd9cc9a767680220b34e` |
| Repository AArch64 Linux | `6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173` | `6c5cb1056200d9a1ab3ec63c92f2c3fc7f81a3dc8c5d20f2c8eb73ee91ef8113` |
| Apple Silicon, ad-hoc signed | `31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72` | `b4ae11d4bdd349a4c2efea792cdec3008e6689ee9c540407b22d4f115fbc3212` |

The Mac build prepended `target a64macos` and a newline. Its assembled source SHA-256 was `ace5d43f108d2cdfcc7196cd82bb311e4df8e180b49aa2572a091189511209ea`. The harness rejected five first-row mutations with exit 65, covering an invalid key, raw opening angle bracket, missing separator, duplicate separator and empty body. The Mac binary also rejected the opening angle bracket.

The native Evidentia kernel (`0e664d3d3f6fd46e84827787ae446e7ca0c2f436aebf121c8f967574a6057cc8`) verified all three instruction-selection laws. Lean 4 independently checked the emitted definitions, proofs and `#print axioms`. Only an action-eligible row with no read-only override includes the edit instruction. The model covers this Boolean decision. Browser behavior is checked separately and the receiving agent remains responsible for its actions.

- `sorry_count: 0`, `native_decide_count: 0`, `axioms: []`
- `broken_model_controls` replaced conjunction with disjunction. Lean rejected both veto properties and native verification failed with exit 76.
