# OM4D02 discovery checks

Tested on 2026-12-13 with the independent engine in Omega Principia. The input was a copy of the graph served by Mind4D at revision `2273ce1f346e60deb27e22c5089056f21293ee09`. The private input, graph identifiers, prompts and screenshots stay local.

## What passed

* Strict Inspector scans of the server and prompt generator returned CLEAN. The generated prompt templates matched the embedded block byte for byte.
* The server matched the previous graph, holonomy, cone, path, impact and gap results across 17 queries after accounting for the new snapshot field. The discovery JSON matched the CLI output. A POST was refused.
* The isolated core, OM4D02, pattern, sync, triage, apply, HTTP droid and watch suites passed 43, 42, 63, 12, 9, 10, 19 and 10 checks respectively. The triage test used its mock. The apply and rollback tests used temporary state. The A10 integration suite passed 14 checks.
* Chrome compared the downloaded report with the original response, followed every signed step in the display, matched the preview with the clipboard and checked the two filters, the three-way example, the narrow view and links back to nodes. A mismatched CRC and a missing engine both suppressed the result. Retrying with a matching snapshot succeeded. The existing selection tests covered eleven patterns, the conflict rows, short loops and hyperedges.

## Replay

Use the local server command in the README with a populated v2 slab. Use a test port and install Playwright with Chromium for these browser tests. Both tests issue only same-origin reads.

```sh
export OM4D_URL=http://127.0.0.1:18152
sh tests/test_patterns_ui.sh
node tests/test_agent_prompts.cjs
node tests/test_collider.cjs
curl -fsS "$OM4D_URL/api/discovery" >build/explorer.json
build/om4d02 "$PWD/data/mindmap.om4d2" >build/native.json
cmp build/native.json build/explorer.json
```

The Linux harness compiler SHA-256 was `34d611ca0415eab1728d3234911d90e74af17ba9ab0c581d559f48274d7ca6d3`. The server built with the Spark checkout compiler `6ac2b1e7bd9b37f8800a0199960f9cb8170707d9fc58f51f3f00125a2d070173`. The Principia engine built with `28fca13d44054e26f78c33d1753fd5c005d08e9144d95985c90bd75b60885072`. The latter's engine binary matched the harness output. The Mac runner used compiler `31e72871859828e19493d7395b9c70ff52e6f318bf1a8739863536d1897e2a72` with target `a64macos` and ad hoc signing. The HTTP server runs on Linux.
