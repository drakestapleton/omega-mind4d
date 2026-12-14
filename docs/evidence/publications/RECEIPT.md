# Coverage of Principia papers in Mind4D

In the 14 December 2026 snapshot all 593 graph papers link to a Loom strand. The Principia library also contains 16 other papers. Paper 599, the OM4D02 study, is one of them. Its version DOI is `10.5281/zenodo.25169460`. The explorer can prepare an investigation for that paper before anyone proposes a new node. A strand records a relationship. Retention requires a separate experiment.

## Inputs and scope

* The base Mind4D revision is `9493b9bec1a47bb0e7f4b7b681479ec55ad1cbe8`. The local OM4D02 file had 1,249 nodes, 3,137 edges and 35 hyperedges. Its SHA-256 was `a355d342cfd9468cd302759a0d39925f3a08432aaa2f1de5aebf812f83d82fb9`. The paired CRC-32C values were `9c59a23d-0dab2456`.
* Principia revision `187112f6d110b3ad1382169d22e0b75679e18d03` supplies `docs/library.json`, SHA-256 `dc5fb63cf1e3e6bdc110281c310a1b3a0cbd088ea8d401299ff30ba619b8ad7f` and CRC-32C `db73f62c`. The response SHA-256 was `f752ac39a1ce416c83e8b1b3daa3fad215e88cb2bac479278043cc4e0e8edb03`. The private graph and response stay local.
* The join matches the numeric suffix of a Zenodo version DOI. Four printed numbers occur twice. An identifier such as x0 alone also need not be unique. Five archived releases have identifiers different from the repository replay. In the graph, 39 paper sources have no x0 and all other stored x0 values match the corresponding replay. Each category is checked independently.
* The server reads the fixed startup file on each GET. It accepts the canonical Principia field order, ASCII identifiers, positive version numbers, fewer than 1,048,576 bytes and at most 4,096 rows. It checks the URL against the DOI and requires unique DOI keys in each input. A file error returns 503. An ambiguous or malformed catalog returns 409. The UI checks the paired graph CRCs and disables copying an unknown selection. The route does not write to the slab, change a model or contact an external service.

## Execution

[Linux builds](native/build.log) record the harness pin, host compiler, sources and executable hashes. The server uses AArch64 Linux sockets and fork. Both that build and the pinned Linux build passed [the same controls](native/api-om4d-httpd.log) on a synthetic slab. The [pin replay](native/api-httpd-pin.log) also confirms that a missing file, a duplicate in either input, an oversized file and malformed rows cannot produce a partial response. The original bytes survived every request.

The [strict server scan](http.inspector) and [generator scan](prompts.inspector) passed. [Apple Silicon](prompt-mac.log) and [the seeded compiler](mcp.json) emitted the same 9,243 bytes as the embedded block. In a scratch copy, changing the tab after the publication key to a space produced exit 65 after a partial write. Only successful output is eligible for comparison or embedding.

[Chrome](pubs-18152.log) compared all 609 selections with independent catalog and graph reads. It checked the exact clipboard, preview and deep link for four kinds of paper and refused unknown and stale selections. [Existing prompt checks](test_agent_prompts.cjs.18152.log) and [collider checks](test_collider.cjs.18152.log) covered the 11 patterns, 31 conflicts, 289 loop candidates, 35 sets and three collider scopes. Requests stayed on the same origin. The local page contains no external URL.

The [regression logs](native/) record the engine, OM4D02, sync, mocked triage, apply, droid, watch, anchors, weight links, weight replay, pattern UI and A10 suites. Tests used an isolated checkout and private droid state. The mocked tests used isolated loopback ports. The live UI checks used the preview on 18152. The 60 Principia references used the restored direction file above. The weight link checks used the pinned objects from the Git stores and the downloaded Yang–Mills volume capsule. The A10 reproduction used Loom `035686f9a8ec6347c3b98dcbf56463a8bee23df6`.

## Proof boundary

[PublicationJoin.lean](../../../proofs/PublicationJoin.lean) starts with decoded rows and proves eight results about lookup, partition, strand coverage and counterexamples to number-based lookup and full coverage. [Lean 4.36.0](lean.log) and the Lean MCP checked `sorry_count: 0`, `native_decide_count: 0` and the union `axioms: [propext, Classical.choice, Quot.sound]`. For the [negative controls](../../../tests/PublicationJoin.lean.in), Lean rejected both false statements. The [diagnostics](reject.log) show why choosing a different DOI or a missing node cannot satisfy the claim. These proofs do not verify the JSON parser or assert the truth of a paper.

The [Lean 4.33.1 import](PublicationJoin.omev2.gz) contains all [eight roots](roots.txt). Evidentia `61ed15d6` checked 1,701 declarations on [Spark](join.log) and [Mac](join-mac.log). Requiring zero axioms gave exit 73. A wrong root gave exit 74. The [separate Boolean model](../../../proofs/publications.espec) has six rules for strand membership and prompt availability. The [native kernel](native.log) accepted those with zero axioms and rejected disjunction in place of conjunction with exit 76.

## Reproduce

From the root after following the build instructions, point the browser check at the same catalog as the server. The first test owns a disposable local HTTP process. The second requires Chrome and Playwright.

```sh
set -eu
bash tests/test_publication_api.sh
OM4D_URL=http://127.0.0.1:18152 OM4D_LIBRARY=../omega-principia/docs/library.json node tests/test_publications.cjs
lean proofs/PublicationJoin.lean
d=$(mktemp -d)
evidentia_frontend emit proofs/publications.espec "$d/test.omev" "$d/test.lean"
cmp "$d/test.omev" proofs/publications.omev
evidentia_kernel --verify "$d/test.omev"
lean "$d/test.lean"
gzip -dc docs/evidence/publications/PublicationJoin.omev2.gz > "$d/join"
root=c7740d81b8374696155c29eb84d09ed2091a86d66ea386205e9bf36eddfd3036
evidentia_kernel_v2 --verify-v2 "$d/join" --require-root "$root" > "$d/replay"
grep -F "slab_merkle_root=$root" "$d/replay"
```
