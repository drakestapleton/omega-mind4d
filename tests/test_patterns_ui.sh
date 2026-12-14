#!/usr/bin/env sh
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Black-box acceptance & regression suite for omega-mind4d live Pattern Discovery UI
# (POSIX sh + Node.js DOM mock; zero Python/C/gcc).

set -eu

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE_URL="${OM4D_URL:-http://127.0.0.1:18140}"
PASS=0
FAIL=0

ok() {
  PASS=$((PASS + 1))
  printf 'PASS: %s\n' "$1"
}

bad() {
  FAIL=$((FAIL + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

cleanup() {
  rm -rf "$TMPD"
}

TMPD="$(mktemp -d)"
trap cleanup EXIT

command -v curl >/dev/null 2>&1 || { echo "ERROR: curl not found" >&2; exit 2; }
command -v node >/dev/null 2>&1 || { echo "ERROR: node not found" >&2; exit 2; }

# 1. Fetch live endpoints from 127.0.0.1:18140
if curl --noproxy '*' -sf "$BASE_URL/health" > "$TMPD/health.json"; then
  ok "GET $BASE_URL/health returned HTTP 200"
else
  bad "GET $BASE_URL/health failed"
fi

if curl --noproxy '*' -sf "$BASE_URL/" > "$TMPD/index.html"; then
  ok "GET $BASE_URL/ returned HTTP 200"
else
  bad "GET $BASE_URL/ failed"
fi

if curl --noproxy '*' -sf "$BASE_URL/api/graph" > "$TMPD/graph.json"; then
  ok "GET $BASE_URL/api/graph returned HTTP 200"
else
  bad "GET $BASE_URL/api/graph failed"
fi

if curl --noproxy '*' -sf "$BASE_URL/api/holonomy" > "$TMPD/holonomy.json"; then
  ok "GET $BASE_URL/api/holonomy returned HTTP 200"
else
  bad "GET $BASE_URL/api/holonomy failed"
fi

curl --noproxy '*' -sf "$BASE_URL/api/gaps" > "$TMPD/gaps.json"

# 2. Check served HTML and run live + synthetic pattern discovery & regression checks in Node
cat <<'EOF' > "$TMPD/runner.js"
'use strict';

const fs = require('fs');
const vm = require('vm');
const path = require('path');

const tmpd = process.argv[2];
const health = JSON.parse(fs.readFileSync(path.join(tmpd, 'health.json'), 'utf8'));
const html = fs.readFileSync(path.join(tmpd, 'index.html'), 'utf8');
const liveGraph = JSON.parse(fs.readFileSync(path.join(tmpd, 'graph.json'), 'utf8'));
const liveHolo = JSON.parse(fs.readFileSync(path.join(tmpd, 'holonomy.json'), 'utf8'));
const liveGaps = JSON.parse(fs.readFileSync(path.join(tmpd, 'gaps.json'), 'utf8'));

let pass = 0;
let fail = 0;
function ok(msg) {
  pass++;
  console.log('PASS: ' + msg);
}
function bad(msg) {
  fail++;
  console.error('FAIL: ' + msg);
}
function assert(cond, msg) {
  if (cond) ok(msg);
  else bad(msg);
}

// --- A. Health endpoint checks ---
assert(
  health.status === 'ok' &&
  health.version === 2 &&
  health.format === 'OM4D02' &&
  health.crc_ok === true &&
  health.node_count === liveGraph.nodes.length &&
  health.edge_count === liveGraph.edges.length &&
  health.holonomy_loops === liveHolo.loops.length &&
  health.holonomy_class === 'INVESTIGATION_CANDIDATE',
  `live /health matches OM4D02 graph/holonomy (${health.node_count} nodes, ${health.edge_count} edges, ${health.holonomy_loops} loops)`
);

// --- B. Served HTML stale-literal scan ---
const staleHtmlChecks = [
  { name: 'standalone 954', re: /\b954\b/ },
  { name: '533 leaf papers', re: /533 leaf papers/i },
  { name: '3 stale omc PINs', re: /3 stale omc PINs/i },
  { name: 'raw TS array edit', re: /raw TS array edit/i },
  { name: '2,482 LESSONS', re: /2,482 LESSONS/i },
  { name: 'LOOP 1 POLICY (5 CLASHES)', re: /LOOP 1 POLICY \(5 CLASHES\)/i },
  { name: 'ADR 0047 vs OM_WAIST_V1', re: /ADR 0047 vs OM_WAIST_V1/ },
  { name: 'Local open-source math model on our own engine', re: /Local open-source math model on our own engine/ },
  { name: 'Inertial Alignment', re: /Inertial Alignment/ },
  { name: 'from 2026-12-12', re: /from 2026-12-12/ },
  { name: '7 Zenodo DOIs', re: /7 Zenodo DOIs/ },
  { name: '651 Dynamic Ideas', re: /651 Dynamic Ideas/ },
  { name: '262.8 GB', re: /262\.8 GB/ },
  { name: 'hardcoded cortex-rs on :18080', re: /still serves archived Rust\/SQLite \(cortex-rs\)/i },
  { name: 'LIVE COLLISION POINT (:18080)', re: /LIVE COLLISION POINT \(:18080\)/ },
  { name: 'STALE LESSON POLLUTION', re: /STALE LESSON POLLUTION/ }
];
for (const chk of staleHtmlChecks) {
  assert(!chk.re.test(html), `served HTML omits stale literal: ${chk.name}`);
}

// --- C. Extract <script> from served HTML and execute in minimal DOM mock ---
const scriptMatches = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
assert(scriptMatches.length >= 1, 'served HTML contains inline <script>');
let scriptBody = scriptMatches[scriptMatches.length - 1][1];

const bootRe = /\bboot\(\);\s*\n?\}\)\(\);\s*$/;
if (!bootRe.test(scriptBody)) {
  bad('unable to instrument boot() tail in served HTML <script>');
  process.exit(1);
}
scriptBody = scriptBody.replace(
  bootRe,
  'globalThis.__OM4D_TEST__ = { state, LENS_TITLES, computeGraphIntelligence, discoverPatternsLive, renderConflictsTab, computeView7Sets, focusLoop, applyLens, setViewMode, recomputeVisible };\n})();'
);

function createMockHarness() {
  const elMap = new Map();
  const noopProxy = new Proxy(() => {}, {
    get(_t, prop) {
      if (prop === 'measureText') return () => ({ width: 48 });
      if (prop === 'createLinearGradient' || prop === 'createRadialGradient') {
        return () => ({ addColorStop() {} });
      }
      return () => {};
    }
  });
  function makeClassList(el) {
    const set = new Set();
    return {
      add(...xs) { xs.forEach(x => set.add(x)); el.className = [...set].join(' '); },
      remove(...xs) { xs.forEach(x => set.delete(x)); el.className = [...set].join(' '); },
      toggle(x, force) {
        const on = force === undefined ? !set.has(x) : !!force;
        if (on) set.add(x); else set.delete(x);
        el.className = [...set].join(' ');
        return on;
      },
      contains(x) { return set.has(x); }
    };
  }
  function makeEl(tag, id) {
    const el = {
      tagName: String(tag || 'DIV').toUpperCase(),
      id: id || '',
      className: '',
      textContent: '',
      innerHTML: '',
      value: '',
      min: '',
      max: '',
      title: '',
      open: false,
      style: {},
      dataset: {},
      children: [],
      onclick: null,
      appendChild(c) { this.children.push(c); return c; },
      addEventListener() {},
      querySelector() { return makeEl('div', ''); },
      querySelectorAll() { return []; },
      getBoundingClientRect() { return { width: 1280, height: 800, left: 0, top: 0 }; },
      getContext() { return noopProxy; },
      focus() {},
      closest() { return null; }
    };
    el.classList = makeClassList(el);
    return el;
  }
  const document = {
    getElementById(id) {
      if (!elMap.has(id)) elMap.set(id, makeEl('div', id));
      return elMap.get(id);
    },
    createElement(tag) { return makeEl(tag, ''); },
    querySelector() { return makeEl('div', ''); },
    querySelectorAll() { return []; },
    addEventListener() {}
  };
  const window = {
    addEventListener() {},
    location: { search: '' },
    devicePixelRatio: 1
  };
  const sandbox = {
    document,
    window,
    fetch: async () => ({
      ok: true,
      status: 200,
      json: async () => ({ id: 0, forward_nodes: [], backward_nodes: [], forward_edges: [], backward_edges: [] })
    }),
    navigator: { clipboard: { writeText: async () => {} } },
    requestAnimationFrame: () => 0,
    URLSearchParams,
    console,
    Math,
    Set,
    Map,
    Infinity,
    isFinite,
    Number,
    String,
    Array,
    Object,
    JSON,
    Promise,
    parseInt,
    parseFloat,
    Error,
    globalThis: null
  };
  sandbox.globalThis = sandbox;
  vm.runInNewContext(scriptBody, sandbox, { filename: 'served-ui-script.js' });
  return { api: sandbox.__OM4D_TEST__, document };
}

function loadSlab(api, g, h) {
  const s = api.state;
  s.format = g.format || (g.version === 2 ? 'OM4D02' : 'OM4D01');
  s.version = g.version || (s.format === 'OM4D02' ? 2 : 1);
  // Layout writes _deg and coordinates. Fault injections must not change the
  // previously loaded graph or a later control's isolated-node count.
  s.nodes = (g.nodes || []).map(n => ({...n}));
  s.edges = g.edges || [];
  s.hyperedges = g.hyperedges || [];
  s.holonomy = h || { loops: [], tensions: [] };
  s.stageW = 1280;
  s.stageH = 800;

  s.nodeById.clear();
  s.nodeBySlug.clear();
  s.adjOut.clear();
  s.adjIn.clear();
  s.adjAll.clear();
  s.degMap.clear();
  s.heById.clear();
  s.nodeHeMap.clear();

  for (const n of s.nodes) {
    s.nodeById.set(n.id, n);
    s.nodeBySlug.set(n.slug, n);
    s.adjOut.set(n.id, []);
    s.adjIn.set(n.id, []);
    s.adjAll.set(n.id, new Set());
    s.degMap.set(n.id, 0);
    s.nodeHeMap.set(n.id, []);
  }
  for (const he of s.hyperedges) {
    s.heById.set(he.id, he);
    for (const nid of (he.members || [])) {
      if (s.nodeHeMap.has(nid)) s.nodeHeMap.get(nid).push(he);
      s.degMap.set(nid, (s.degMap.get(nid) || 0) + 1);
    }
  }
  for (const e of s.edges) {
    if (s.adjOut.has(e.src)) s.adjOut.get(e.src).push(e);
    if (s.adjIn.has(e.dst)) s.adjIn.get(e.dst).push(e);
    if (s.adjAll.has(e.src)) s.adjAll.get(e.src).add(e.dst);
    if (s.adjAll.has(e.dst)) s.adjAll.get(e.dst).add(e.src);
    s.degMap.set(e.src, (s.degMap.get(e.src) || 0) + 1);
    s.degMap.set(e.dst, (s.degMap.get(e.dst) || 0) + 1);
  }
  api.computeGraphIntelligence();
  api.discoverPatternsLive();
  if (typeof api.renderConflictsTab === 'function') api.renderConflictsTab();
  api.recomputeVisible();
  return s;
}

// Independent black-box reference classifiers from SPEC.md
function analyzeSlab(g, h) {
  const supIds = new Set();
  for (const n of (g.nodes || [])) {
    if (n.disposition === 'SUPERSEDED' || n.disposition === 'REJECTED_ARCHIVE') supIds.add(n.id);
  }
  for (const e of (g.edges || [])) {
    if (e.rel === 'supersedes') supIds.add(e.src);
  }
  const isSup = id => supIds.has(id);
  const isTension = e => e && (e.rel === 'contradicts' || e.rel === 'interferes-with');
  const isActiveTension = e => (
    isTension(e) &&
    e.disposition !== 'SUPERSEDED' &&
    e.disposition !== 'REJECTED_ARCHIVE' &&
    !isSup(e.src) &&
    !isSup(e.dst)
  );
  const activeEdges = (g.edges || []).filter(isActiveTension);
  const supEdges = (g.edges || []).filter(e => isTension(e) && !isActiveTension(e));

  const activeLoops = [];
  const supLoops = [];
  const pureSupLoops = [];
  const otherLoops = [];
  for (const lp of (h.loops || [])) {
    const es = lp.edges || [];
    if (es.some(isActiveTension)) activeLoops.push(lp);
    else if (es.some(isTension)) supLoops.push(lp);
    else if (es.some(e => e.rel === 'supersedes')) pureSupLoops.push(lp);
    else otherLoops.push(lp);
  }
  return { supIds, isSup, isTension, isActiveTension, activeEdges, supEdges, activeLoops, supLoops, pureSupLoops, otherLoops };
}

function patText(p) {
  return [p.tag, p.metric, p.title, p.subtitle, p.finding, p.unlock, p.action].join('\n');
}

// --- D. Live OM4D02 Slab Verification ---
const { api: liveApi, document: liveDoc } = createMockHarness();
liveApi.state.gaps = liveGaps;
const liveState = loadSlab(liveApi, liveGraph, liveHolo);
const liveRef = analyzeSlab(liveGraph, liveHolo);

// D1. Loop partition exactness and expected live OM4D02 counts
const partSum = liveRef.activeLoops.length + liveRef.supLoops.length + liveRef.pureSupLoops.length + liveRef.otherLoops.length;
assert(partSum === liveHolo.loops.length, `loop partition sums exactly to ${liveHolo.loops.length} (got ${partSum})`);
assert(
  liveRef.activeLoops.length === 0 &&
  liveRef.activeEdges.length === 1 &&
  liveRef.supIds.has(liveState.nodes.find(n => n.slug === 'mm:github-tidy-up')?.id) &&
  liveRef.supEdges.some(e => liveState.nodeById.get(e.src)?.slug === 'mm:2026-11-11-github-to-interplane-porting-layer-and-verified-op' && liveState.nodeById.get(e.dst)?.slug === 'mm:github-tidy-up' && e.rel === 'contradicts') &&
  liveRef.supEdges.filter(e => e.metric === 'POSITIVE_CE_DELTA' &&
    e.disposition === 'SUPERSEDED' && liveState.nodeById.get(e.src)?.slug === 'tool:loom_om4_weave' &&
    liveState.nodeById.get(e.dst)?.slug.startsWith('queue:')).length === 2 &&
  liveRef.activeEdges.every(e => e.metric !== 'POSITIVE_CE_DELTA') &&
  liveRef.otherLoops.length === 0 &&
  liveRef.supLoops.length > 0 &&
  liveRef.pureSupLoops.length > 0,
  `live OM4D02 partition: ${liveRef.activeLoops.length} active open tension loops (${liveRef.activeEdges.length} active tension edges), ${liveRef.supLoops.length} superseded history, ${liveRef.pureSupLoops.length} pure supersedes evolution, ${liveRef.otherLoops.length} other`
);

// Check computeGraphIntelligence active tension separation
const activeTensionNodeExpected = new Set();
for (const e of liveRef.activeEdges) {
  activeTensionNodeExpected.add(e.src);
  activeTensionNodeExpected.add(e.dst);
}
const lensTensions = liveState.lensSets['tensions'] || new Set();
const lensAllMatchActive = [...lensTensions].every(id => activeTensionNodeExpected.has(id)) &&
  [...activeTensionNodeExpected].every(id => lensTensions.has(id));
assert(
  lensAllMatchActive,
  `computeGraphIntelligence() lensSets['tensions'] contains strictly the ${activeTensionNodeExpected.size} active open tension nodes (got ${lensTensions.size})`
);

// Check renderConflictsTab shows active loops first (not truncated behind 105 pure supersedes loops)
const loopsListEl = liveDoc.getElementById('holo-loops-list');
const tabHoloCnt = String(liveDoc.getElementById('tab-holo-cnt').textContent || '');
const pillLoopsTxt = String(liveDoc.getElementById('pill-loops').textContent || '');
assert(
  loopsListEl.children.length > 0 &&
    (liveRef.activeLoops.length > 0
      ? /ACTIVE|OPEN/i.test(loopsListEl.children[0].innerHTML || '')
      : /SUPERSEDED|HIST|EVOL/i.test(loopsListEl.children[0].innerHTML || '')),
  `renderConflictsTab() prioritizes ${liveRef.activeLoops.length > 0 ? 'ACTIVE_OPEN_TENSION' : 'SUPERSEDED_HISTORY (0 active open loops)'} loops first in #holo-loops-list`
);
assert(
  tabHoloCnt.includes(String(liveRef.activeEdges.length)) && pillLoopsTxt.includes(String(liveRef.activeLoops.length)),
  `Conflicts tab & pill report active counts (${tabHoloCnt} / ${pillLoopsTxt})`
);

// D2. Pattern 1 (leverage-hitting-set)
const p1 = liveState.patterns.find(p => p.id === 'leverage-hitting-set');
assert(!!p1, 'Pattern 1 (leverage-hitting-set) present');
if (p1) {
  const s1 = p1.buildScene();
  const p1Txt = patText(p1);
  const leftCards = s1.cards.filter(c => c.x < 0);
  const rightCards = s1.cards.filter(c => c.x > 0);
  const allSelectedIds = [...new Set([...(p1.evidenceIds || []), ...leftCards.map(c => c.id)])];

  if (liveRef.activeLoops.length === 0) {
    assert(
      p1.tag === 'SHORT CYCLE CHECK' && /2–4/.test(p1.title) && /Collider/.test(p1.unlock) &&
        p1.sev === 'sev-teal' && (p1.evidenceIds || []).length === 0,
      `Pattern 1 limits its zero result to the short scan (sev=${p1.sev}, evidenceIds=${(p1.evidenceIds || []).length} hubs)`
    );
  } else {
    assert(
      allSelectedIds.length > 0 && allSelectedIds.every(id => !liveRef.isSup(id)),
      `Pattern 1 hitting set selects only !isSupersededNode(id) nodes (${allSelectedIds.length} hubs)`
    );
  }

  // Check 100% coverage of activeTensionLoops by selected hubs
  const hitIdSet = new Set(allSelectedIds);
  const uncovered = liveRef.activeLoops.filter(lp => !(lp.nodes || []).some(id => hitIdSet.has(id)));
  assert(
    uncovered.length === 0,
    `Pattern 1 hitting set covers 100% of ${liveRef.activeLoops.length} activeTensionLoops (uncovered=${uncovered.length})`
  );

  assert(
    (/Z_4|Z4|INVESTIGATION_CANDIDATE/i.test(p1Txt)) && !/Contradiction Loops|contradiction cycles/i.test(p1Txt),
    'Pattern 1 uses Z_4 / INVESTIGATION_CANDIDATE terminology instead of conflated Contradiction Loops'
  );
  assert(
    p1Txt.includes(String(liveRef.activeLoops.length)) &&
    p1Txt.includes(String(liveRef.activeEdges.length)) &&
    p1Txt.includes(String(liveRef.supLoops.length)) &&
    p1Txt.includes(String(liveRef.pureSupLoops.length)),
    `Pattern 1 reports exact live counts (${liveRef.activeLoops.length} active, ${liveRef.activeEdges.length} active tension edges, ${liveRef.supLoops.length} superseded, ${liveRef.pureSupLoops.length} pure supersedes)`
  );
  assert(
    !/3 stale omc PINs|raw TS array edit|ADR 0047 vs OM_WAIST_V1/i.test(p1Txt),
    'Pattern 1 contains zero stale hardcoded action strings'
  );
  assert(
    s1.cards.length > 0 && (liveRef.activeLoops.length === 0 ? s1.links.length === 0 : (rightCards.length > 0 && s1.links.length > 0)),
    `Pattern 1 buildScene() renders cleanly (${s1.cards.length} cards, ${s1.links.length} links)`
  );

  // Verify all 5 collapsed hubs are no longer in the live active hitting set (REG2 covers 0-direct-tension hub link emission)
  for (const collapsedSlug of [
    'repo:omega-mv',
    'mm:2026-10-21-35b-4-bit-experts-not-accurate-enough-yet',
    'cortex:m1-xor-interference',
    'principia:paused-67-69',
    'principia:pillar-foundations'
  ]) {
    const cn = liveState.nodeBySlug.get(collapsedSlug);
    assert(
      !!cn && !hitIdSet.has(cn.id),
      `Pattern 1 live hitting set no longer includes collapsed hub ${collapsedSlug}`
    );
  }
}

// D3. Pattern 4 (split-brain-cortex)
const p4 = liveState.patterns.find(p => p.id === 'split-brain-cortex');
assert(!!p4, 'Pattern 4 (split-brain-cortex) present');
if (p4) {
  const s4 = p4.buildScene();
  const p4Txt = patText(p4);
  const p4SceneStr = JSON.stringify({ banners: s4.banners, cards: s4.cards });
  assert(
    p4.sev === 'sev-teal' && !/sev-crit/i.test(p4.sev),
    `Pattern 4 reflects unified healthy state (sev=${p4.sev})`
  );
  assert(
    !/cortex-rs|2,482 LESSONS \/ 0 SUPERSEDES|LIVE COLLISION POINT \(:18080\)|STALE LESSON POLLUTION/i.test(p4Txt + '\n' + p4SceneStr),
    'Pattern 4 text and buildScene() omit stale :18080 cortex-rs / 2,482 LESSONS / error labels'
  );
  assert(
    !s4.cards.some(c => String(c.accent || '').toLowerCase() === '#ef4444'),
    'Pattern 4 buildScene() has zero #ef4444 error-red cards on unified live slab'
  );
}

// D3b. Pattern 2B (weight-surgery-ancestry)
const pWs = liveState.patterns.find(p => p.id === 'weight-surgery-ancestry');
assert(!!pWs, 'Pattern 2B (weight-surgery-ancestry) present');
if (pWs) {
  const wsTxt = patText(pWs);
  const wsHe = (liveState.hyperedges || []).find(h => h.slug === 'he:weight-surgery-ancestry-bridge');
  assert(
    pWs.sev === 'sev-teal' && pWs.metric.includes('0 downstream thematic') &&
    wsHe && wsHe.epistemic_state === 'FORMALLY_PROVED' && /All downstream Conductor and Loom/i.test(wsTxt),
    `Pattern 2B (weight-surgery-ancestry) promotes all 6 downstream edges + hyperedge to solid Lean 4 CODE-PROOF (sev=${pWs.sev}, metric=${pWs.metric})`
  );
}

// Losing a reference must not turn an empty set of dashed edges into a pass.
const bridges = liveGraph.edges.filter(e => (e.metric || '').includes(';consumer='));
assert(bridges.length === 6 && pWs.metric.includes('6/6 imports'), 'all six exact import pairs represented');
for (const edge of bridges) {
  const fixture = createMockHarness().api;
  const subset = { ...liveGraph, edges: liveGraph.edges.filter(e => e !== edge) };
  const pat = loadSlab(fixture, subset, liveHolo).patterns.find(p => p.id === 'weight-surgery-ancestry');
  assert(pat && pat.sev !== 'sev-teal' && pat.metric.includes('5/6 imports'),
    'removing ' + edge.src + ' to ' + edge.dst + ' breaks the import group');
}
const radar = liveState.patterns.find(p => p.id === 'om3-om4-gap-radar');
function modifiedPattern(g, id, gaps = liveGaps) {
  const view = createMockHarness().api;
  view.state.gaps = gaps;
  return loadSlab(view, g, liveHolo).patterns.find(p => p.id === id);
}
for (const patch of [{ disposition: 'SUPERSEDED' }, { members: [] }, { metric: '' },
                     { epistemic_state: null, z: 3 }]) {
  const altered = liveGraph.hyperedges.map(h => h.slug === 'he:weight-surgery-ancestry-bridge'
    ? {...h, ...patch} : h);
  assert(modifiedPattern({...liveGraph, hyperedges: altered}, 'weight-surgery-ancestry').sev !== 'sev-teal',
    'the import group needs explicit, complete evidence for ' + Object.keys(patch)[0]);
}
for (const patch of [{epistemic_state: null, z: 3}, {prov: 'basis=code-proof'}, {disposition: 'SUPERSEDED'}]) {
  const altered = liveGraph.edges.map(e => e === bridges[0] ? {...e, ...patch} : e);
  assert(modifiedPattern({...liveGraph, edges: altered}, 'weight-surgery-ancestry').metric.includes('5/6 imports'),
    'the first proof link must supply ' + Object.keys(patch)[0]);
}
const cycleSlugs = ['cap:m9_cycle1_mobius_zeta_unit', 'cap:m9_cycle2_composed_mz_case270'];
const hasRetention = p => p.finding.includes('retained 6/6 cases in each');
assert(hasRetention(radar) && radar.finding.includes('6 archived rejection records, including 2 M9 attempts') &&
  radar.subtitle.includes('10 OM milestones, 11 Artisan milestones and 10 capabilities'),
  'M9 attempts are a subset of the archive. Artisan milestones are counted separately');
for (const slug of [...cycleSlugs, 'guard:m9-external', 'fail:m9_attempt0_obs_drop', 'fail:m9_attempt1_nonexact_fold']) {
  const node = liveGraph.nodes.find(n => n.slug === slug);
  assert(node && radar.evidenceIds.includes(node.id) && radar.buildScene().cards.some(c => c.id === node.id),
    'retention evidence includes ' + slug);
  for (const patch of [{metric: ''}, {disposition: 'SUPERSEDED'}, {epistemic_state: null}]) {
    const changed = liveGraph.nodes.map(n => n === node ? {...n, ...patch} : n);
    const partial = modifiedPattern({...liveGraph, nodes: changed}, radar.id);
    assert(!hasRetention(partial) && partial.finding.includes('individual retention in Cycles 1 and 2 is incomplete'),
      'M9 needs ' + slug + ' field ' + Object.keys(patch)[0]);
  }
}
for (const tag of ['CYCLE1_ADMITTED', 'CYCLE2_IMPORTS_CYCLE1', 'BREAKER_RC_73', 'BREAKER_RC_76',
                   'individual=MANDATORY|source=EXTERNAL']) {
  const edges = liveGraph.edges.filter(e => e.metric !== tag);
  const partial = modifiedPattern({...liveGraph, edges}, radar.id);
  assert(!hasRetention(partial) && partial.action.includes('external transcript'), 'M9 needs ' + tag);
}
const missingReceipt = liveGraph.nodes.map(n => n.slug === 'guard:m9-external' ? {...n, source: ''} : n);
assert(!hasRetention(modifiedPattern({...liveGraph, nodes: missingReceipt}, radar.id)),
  'M9 requires the measured external transcript');
const missingGuard = modifiedPattern({...liveGraph, nodes: missingReceipt}, radar.id);
assert(missingGuard.metric.includes('2 open') && missingGuard.metric.includes('0 local replays') &&
  missingGuard.metric.includes('2 transfer failures'), 'local results require the independent transcript even when the gap response is stale');
// Keep the node, the HTTP response and all local links consistent while
// substituting a plausible number or one entire (wrong) SHA-256.
function substituteReplay(slug, key, altered) {
  const item = liveGraph.nodes.find(n => n.slug === slug);
  const field = slug.startsWith('transfer:') ? 'transfer_rejections' : 'local_replays';
  const replaceItem = n => n.slug === slug ? {...n, [key]: altered} : n;
  const edges = liveGraph.edges.map(e => key === 'source' && e.prov === item.source &&
    (e.dst === item.id || e.src === item.id) ? {...e, prov: altered} : e);
  const gaps = {...liveGaps, [field]: liveGaps[field].map(replaceItem)};
  return modifiedPattern({...liveGraph, edges, nodes: liveGraph.nodes.map(replaceItem)}, radar.id, gaps);
}
const pcopy = 'crystal:01_physics_ym_council7_w025';
const ptail = 'transfer:01_physics_ym_council7_w025';
const bogusHash = 'sha256:' + 'b'.repeat(64);
assert(substituteReplay(pcopy, 'source', bogusHash).metric.includes('1 open') &&
  substituteReplay(pcopy, 'metric', 'ce_delta=-0.000958|windows=32/32|lost=0|promotion=NONE').metric.includes('1 open'),
  'consistent links still require the published hash and actual delta');
assert(substituteReplay(ptail, 'source', bogusHash).metric.includes('1 transfer failure') &&
  substituteReplay(ptail, 'metric', 'scope=SUFFIX|blocks=212|lost=4|promotion=BLOCKED').metric.includes('1 transfer failure'),
  'reject coherent substitutions for a suffix count or evidence digest');
const repeated = {...liveGaps, local_replays: [liveGaps.local_replays[0], liveGaps.local_replays[0]]};
assert(modifiedPattern(liveGraph, radar.id, repeated).metric.includes('0 local replays'),
  'duplicate replay records cannot close a second queue entry');
const orphanedReplay = liveGraph.edges.filter(e => e.metric !== 'frozen=3138|lost=0|gained=4');
const unsupported = modifiedPattern({...liveGraph, edges: orphanedReplay}, radar.id);
assert(unsupported.metric.includes('1 open') && unsupported.metric.includes('1 local replays') &&
  unsupported.metric.includes('2 transfer failures'), 'each local replay needs its own checked guard link');
// Rebuild the paper set from the graph delivered with this response. A
// citation covers either endpoint if the endpoint is a paper. The audited
// Principia weave can change independently of these M13 records.
function matchesCitationInventory(graph, gaps) {
  const cites = graph.edges.filter(e =>
    [e.prov, e.metric].some(s => (s || '').split('|').includes('basis=citation')));
  const endpoints = new Set(cites.flatMap(e => [e.src, e.dst]));
  const papers = graph.nodes.filter(n => n.kind === 'paper');
  const cited = papers.filter(n => endpoints.has(n.id));
  const missing = new Map(papers.filter(n => !endpoints.has(n.id)).map(n => [n.id, n.slug]));
  const summary = gaps.summary;
  return cites.length > 0 && cited.length > 0 && papers.length === summary.total_papers &&
    cites.length === summary.citation_edges && cited.length === summary.cited_papers &&
    missing.size === summary.zero_citation_papers && missing.size === gaps.zero_citation_papers.length &&
    gaps.zero_citation_papers.every(p => missing.has(p.id) && missing.get(p.id) === p.slug && missing.delete(p.id)) &&
    missing.size === 0;
}
assert(liveGaps.summary.local_replays === 2 && liveGaps.summary.rejected_archive_nodes === 6 &&
  liveGaps.summary.unencapsulated_papers === 0 && liveGaps.summary.crystallization_queue === 0 &&
  matchesCitationInventory(liveGraph, liveGaps),
  'the local replay supplement preserves the citation and rejection inventory');
const staleCitations = {...liveGaps.summary, citation_edges: liveGaps.summary.citation_edges + 1};
assert(!matchesCitationInventory(liveGraph, {...liveGaps, summary: staleCitations}),
  'a stale citation edge count fails even when the paper totals agree');
// Keep exercising identity checks even if every live paper acquires a citation.
const samplePapers = [1, 2, 3, 4].map(id => ({id, slug: 'paper:sample' + id, kind: 'paper'}));
const exampleGraph = {nodes: samplePapers, edges: [
  {src: 1, dst: 2, prov: 'basis=citation|source=fixture'},
  {src: 3, dst: 4, prov: 'basis=thematic'}
]};
const sampleGaps = {
  summary: {total_papers: 4, cited_papers: 2, zero_citation_papers: 2, citation_edges: 1},
  zero_citation_papers: samplePapers.slice(2)
};
assert(matchesCitationInventory(exampleGraph, sampleGaps),
  'citation counts cover both endpoints and exclude thematic neighbors');
const wrongPapers = [{...samplePapers[2], slug: 'paper:wrong'}, samplePapers[3]];
assert(!matchesCitationInventory(exampleGraph, {...sampleGaps, zero_citation_papers: wrongPapers}),
  'a changed paper identity fails even with a matching count');
const duplicatePaper = [samplePapers[2], samplePapers[2]];
assert(!matchesCitationInventory(exampleGraph, {...sampleGaps, zero_citation_papers: duplicatePaper}),
  'repeating a zero-citation paper cannot conceal another paper');
assert(liveGaps.crc_ok && liveGaps.local_replays.length === liveGaps.summary.local_replays &&
  liveGaps.crystallization_queue.length === liveGaps.summary.crystallization_queue &&
  radar.metric.includes(liveGaps.local_replays.length + ' local replays') &&
  radar.metric.includes(liveGaps.crystallization_queue.length + ' open'), 'gap API and radar agree');
assert(radar.finding.includes('672-byte OMSC01') && radar.finding.includes('-0.000959') &&
  radar.finding.includes('-0.000618') && radar.action.includes('external breaker') &&
  !/Encapsulate none|crystallize queued strands/.test(radar.action), 'the two guarded replays and capsule have actionable evidence');
assert(liveGaps.summary.transfer_rejections === 2 && liveGaps.transfer_rejections.length === 2 &&
  radar.metric.includes('2 transfer failures') && radar.sev === 'sev-gold' && radar.action.includes('Keep promotion blocked'),
  'suffix rejections stay visible beside the two local results');
for (const record of liveGaps.transfer_rejections) {
  assert(radar.evidenceIds.includes(record.id) && radar.finding.includes(record.title) &&
    radar.buildScene().cards.some(c => c.id === record.id && c.badge.includes('TRANSFER BLOCKED')),
    'a suffix rejection needs its own finding, source and badge for ' + record.slug);
  const noLink = liveGraph.edges.filter(e => !(e.src === record.id && e.rel === 'depends-on'));
  const filtered = modifiedPattern({...liveGraph, edges: noLink}, radar.id);
  assert(filtered.sev === 'sev-gold' && filtered.metric.includes('1 transfer failure') &&
    filtered.finding.includes('missing or inconsistent'), 'detached transfer data stays unresolved for ' + record.slug);
}
const staleTransfer = modifiedPattern(liveGraph, radar.id, {...liveGaps, transfer_rejections: []});
assert(staleTransfer.sev === 'sev-gold' && staleTransfer.finding.includes('missing or inconsistent'),
  'an empty or stale suffix response cannot authorize promotion');
const noGaps = loadSlab(createMockHarness().api, liveGraph, liveHolo).patterns.find(p => p.id === 'om3-om4-gap-radar');
assert(noGaps.metric.includes(liveGraph.nodes.filter(n => n.slug.startsWith('queue:')).length + ' open'),
  'without the verified gap list the queue stays visible');
for (const stale of [{...liveGaps, crc_ok: false}, {...liveGaps, local_replays: null},
    {...liveGaps, local_replays: liveGaps.local_replays.slice(0, 1)},
    {...liveGaps, summary: {...liveGaps.summary, total_nodes: 1}}]) {
  assert(modifiedPattern(liveGraph, radar.id, stale).metric.includes('2 open'),
    'unverified or stale gaps cannot close either queue item');
}
for (const record of liveGaps.local_replays) {
  const altered = liveGraph.edges.filter(e => !(e.rel === 'supersedes' && e.dst === record.id));
  assert(modifiedPattern({...liveGraph, edges: altered}, radar.id).metric.includes('1 open'),
    'stale API with missing edge cannot close ' + record.slug);
}
const noCapsuleLink = liveGraph.edges.filter(e => e.metric !== 'purpose=provenance_only|local=1');
const missingEnvelope = modifiedPattern({...liveGraph, edges: noCapsuleLink}, radar.id);
assert(missingEnvelope.sev === 'sev-gold' && missingEnvelope.action.includes('paper:ym-volume-25136494'),
  'a superseded external marker without its binding remains open');

// D4. Pattern 5 (paused-goldmine-paradox)
const p5 = liveState.patterns.find(p => p.id === 'paused-goldmine-paradox');
assert(!!p5, 'Pattern 5 (paused-goldmine-paradox) present');
if (p5) {
  const s5 = p5.buildScene();
  const p5Txt = patText(p5);
  const p5SceneStr = JSON.stringify({ banners: s5.banners, cards: s5.cards });
  assert(
    !/0 direct contradictions|0 clashes|LOOP 1 POLICY \(5 CLASHES\)|#1 single conflict node \(0/i.test(p5Txt + '\n' + p5SceneStr),
    'Pattern 5 handles dirConflicts === 0 cleanly without "0 direct contradictions" / "0 clashes" / "5 CLASHES"'
  );
  const cNode = liveState.nodeBySlug.get('principia:pillar-combinatorics');
  const nNode = liveState.nodeBySlug.get('principia:pillar-number-theory');
  const tNode = liveState.nodeBySlug.get('principia:pillar-timeless-hec');
  const cCnt = cNode ? (liveState.pillarLeafMap.get(cNode.id) || []).length : -1;
  const nCnt = nNode ? (liveState.pillarLeafMap.get(nNode.id) || []).length : -1;
  const tCnt = tNode ? (liveState.pillarLeafMap.get(tNode.id) || []).length : -1;
  assert(
    cCnt > 0 && nCnt > 0 && tCnt > 0 &&
    p5.finding.includes(String(cCnt)) && p5.finding.includes(String(nCnt)) && p5.finding.includes(String(tCnt)) &&
    p5SceneStr.includes(String(cCnt)) && p5SceneStr.includes(String(nCnt)) && p5SceneStr.includes(String(tCnt)) &&
    !/\b57 papers\b|\b24 papers\b|\b22 papers\b|\+185\b/.test(p5Txt + '\n' + p5SceneStr),
    `Pattern 5 uses consistent live state.pillarLeafMap counts (${cCnt}/${nCnt}/${tCnt}) across finding and buildScene()`
  );
  const csmNode = liveState.nodeBySlug.get('principia:cortex-supply-math');
  const csmCardIds = new Set(s5.cards.map(c => c.id));
  const core5Slugs = ['paper:paper20', 'paper:paper64', 'paper:paper80', 'paper:paper140', 'paper:paper300'];
  const core5Present = core5Slugs.every(sl => {
    const nd = liveState.nodeBySlug.get(sl);
    return nd && csmCardIds.has(nd.id);
  });
  const csmSeen = new Set();
  if (csmNode) {
    for (const e of liveState.edges) {
      const oid = e.src === csmNode.id ? e.dst : (e.dst === csmNode.id ? e.src : -1);
      if (oid < 0) continue;
      const on = liveState.nodeById.get(oid);
      if (on && on.kind === 'paper') csmSeen.add(oid);
    }
  }
  assert(
    !!csmNode && csmCardIds.has(csmNode.id) && core5Present && csmSeen.size >= 12 &&
    p5.finding.includes(String(csmSeen.size)) && p5SceneStr.includes(String(csmSeen.size)) &&
    p5.action.includes('gate_cortex_supply_math.sh') && /Outreach.*deleted|#67-#69.*frozen/i.test(p5.action),
    `Pattern 5 renders principia:cortex-supply-math + Core 5 dynamically (${csmSeen.size} linked supply papers, gate_cortex_supply_math.sh)`
  );
}

// D5. Pattern 6 (today-session-convergence)
const p6 = liveState.patterns.find(p => p.id === 'today-session-convergence');
assert(!!p6, 'Pattern 6 (today-session-convergence) present');
if (p6) {
  const s6 = p6.buildScene();
  const p6Txt = patText(p6);
  // Reject stale hardcoded pre-closure narrative phrases (note: live nodes 964/949 legitimately have "2026-12-12" / "7 Zenodo DOIs" in their node titles)
  assert(
    !/from 2026-12-12|Bazinga OMZA01, Omega Halo M2 \+ OM_WAIST_V1|ADR 0047 vs OM_WAIST_V1|651 Dynamic Ideas|262\.8 GB/i.test(p6Txt),
    'Pattern 6 omits hardcoded stale narrative phrases (from 2026-12-12 / Bazinga OMZA01, Omega Halo M2 + OM_WAIST_V1 / ADR 0047 vs OM_WAIST_V1 / 651 Dynamic Ideas / 262.8 GB)'
  );
  assert(
    s6.cards.length > 0 && s6.links.length >= 0,
    `Pattern 6 buildScene() renders live session convergence (${s6.cards.length} cards, ${s6.links.length} links)`
  );
  assert(
    p6.metric.includes('0 clash') && /0 active session collisions remain/i.test(p6Txt),
    `Pattern 6 reflects 0 active session collisions after live Spark ops closures (metric=${p6.metric})`
  );
}

// D6. Pattern 7 (hidden-missing-links)
const p7 = liveState.patterns.find(p => p.id === 'hidden-missing-links');
assert(!!p7, 'Pattern 7 (hidden-missing-links) present');
if (p7) {
  const p7Txt = patText(p7);
  const paperCnt = liveState.nodes.filter(n => n.kind === 'paper').length;
  assert(
    p7Txt.includes(String(paperCnt)),
    `Pattern 7 reports live paper count (${paperCnt}) dynamically`
  );
  assert(
    p7Txt.includes('0 orphan ideas') &&
    !/Local open-source math model on our own engine|Inertial Alignment|OM4D01 shards/i.test(p7Txt),
    'Pattern 7 reports 0 orphan ideas with zero hardcoded stale orphan titles or "OM4D01 shards"'
  );
  const s7 = p7.buildScene();
  const liveIso = liveState.nodes.filter(n => n._deg === 0).length;
  const liveAiLinks = s7.links.filter(l => l.rel === 'ai-match').length;
  assert(
    liveIso === 0 && liveAiLinks === 0 &&
    /5 lexical-homonym false positives audited & rejected/i.test(p7Txt) &&
    /0 isolated non-idea nodes/i.test(p7Txt),
    `Pattern 7 closes isolated nodes (${liveIso}) and filters 5 audited lexical homonyms (unreviewed gold ai-match links=${liveAiLinks})`
  );
}

// --- E. Synthetic Negative-Control & Regression Tests ---

// NC1: Custom gauge=1 supports edge in loop without rel==='supersedes' MUST NOT be PURE_SUPERSEDES_EVOLUTION
{
  const { api } = createMockHarness();
  const g = {
    version: 2, format: 'OM4D02', crc_ok: true,
    nodes: [
      { id: 1, slug: 'n:a', title: 'Node A', kind: 'note', x: 0, y: 0, z: 2, t: 10, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 2, slug: 'n:b', title: 'Node B', kind: 'note', x: 10, y: 0, z: 2, t: 20, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 3, slug: 'n:c', title: 'Node C', kind: 'note', x: 20, y: 0, z: 2, t: 30, disposition: 'ACTIVE', epistemic_state: 'MEASURED' }
    ],
    edges: [
      { src: 1, dst: 2, rel: 'supports', weight: 900, holonomy: 1, t: 15, disposition: 'ACTIVE' },
      { src: 2, dst: 3, rel: 'depends-on', weight: 900, holonomy: 0, t: 25, disposition: 'ACTIVE' },
      { src: 3, dst: 1, rel: 'proves', weight: 900, holonomy: 0, t: 35, disposition: 'ACTIVE' }
    ],
    hyperedges: []
  };
  const h = {
    loops: [{
      kind: '3-cycle', holonomy: 1, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false,
      nodes: [1, 2, 3],
      edges: g.edges
    }],
    tensions: []
  };
  const s = loadSlab(api, g, h);
  const p1nc = s.patterns.find(p => p.id === 'leverage-hitting-set');
  const txt = patText(p1nc);
  assert(
    !/1\s+pure\s+`?supersedes`?/i.test(txt) && !/1\s+supersedes\s+evolution/i.test(txt),
    'NC1: custom gauge=1 supports loop without rel==="supersedes" is NOT classified as PURE_SUPERSEDES_EVOLUTION'
  );
}

// NC2: High-degree SUPERSEDED node in active tension loops MUST NOT be selected by Pattern 1 hitting set
{
  const { api } = createMockHarness();
  const g = {
    version: 2, format: 'OM4D02', crc_ok: true,
    nodes: [
      { id: 1, slug: 'n:sup_hub', title: 'Superseded Hub', kind: 'note', x: 0, y: 0, z: 1, t: 10, disposition: 'SUPERSEDED', epistemic_state: 'INFERRED' },
      { id: 2, slug: 'n:a1', title: 'Active A1', kind: 'note', x: 10, y: 0, z: 2, t: 20, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 3, slug: 'n:b1', title: 'Active B1', kind: 'note', x: 20, y: 0, z: 2, t: 21, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 4, slug: 'n:a2', title: 'Active A2', kind: 'note', x: 30, y: 0, z: 2, t: 22, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 5, slug: 'n:b2', title: 'Active B2', kind: 'note', x: 40, y: 0, z: 2, t: 23, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 6, slug: 'n:a3', title: 'Active A3', kind: 'note', x: 50, y: 0, z: 2, t: 24, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 7, slug: 'n:b3', title: 'Active B3', kind: 'note', x: 60, y: 0, z: 2, t: 25, disposition: 'ACTIVE', epistemic_state: 'MEASURED' }
    ],
    edges: [
      { src: 2, dst: 3, rel: 'contradicts', weight: 900, holonomy: 2, t: 20, disposition: 'ACTIVE' },
      { src: 3, dst: 1, rel: 'supports', weight: 900, holonomy: 0, t: 20, disposition: 'ACTIVE' },
      { src: 1, dst: 2, rel: 'supports', weight: 900, holonomy: 0, t: 20, disposition: 'ACTIVE' },
      { src: 4, dst: 5, rel: 'contradicts', weight: 900, holonomy: 2, t: 22, disposition: 'ACTIVE' },
      { src: 5, dst: 1, rel: 'supports', weight: 900, holonomy: 0, t: 22, disposition: 'ACTIVE' },
      { src: 1, dst: 4, rel: 'supports', weight: 900, holonomy: 0, t: 22, disposition: 'ACTIVE' },
      { src: 6, dst: 7, rel: 'contradicts', weight: 900, holonomy: 2, t: 24, disposition: 'ACTIVE' },
      { src: 7, dst: 1, rel: 'supports', weight: 900, holonomy: 0, t: 24, disposition: 'ACTIVE' },
      { src: 1, dst: 6, rel: 'supports', weight: 900, holonomy: 0, t: 24, disposition: 'ACTIVE' }
    ],
    hyperedges: []
  };
  const h = {
    loops: [
      { kind: '3-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 2, 3], edges: g.edges.slice(0, 3) },
      { kind: '3-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 4, 5], edges: g.edges.slice(3, 6) },
      { kind: '3-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 6, 7], edges: g.edges.slice(6, 9) }
    ],
    tensions: [g.edges[0], g.edges[3], g.edges[6]]
  };
  const s = loadSlab(api, g, h);
  const p1nc = s.patterns.find(p => p.id === 'leverage-hitting-set');
  const sc = p1nc.buildScene();
  const leftIds = sc.cards.filter(c => c.x < 0).map(c => c.id);
  const selected = new Set([...(p1nc.evidenceIds || []), ...leftIds]);
  assert(
    !selected.has(1) && selected.size === 3,
    `NC2: high-degree SUPERSEDED node excluded from Pattern 1 hitting set (selected=${[...selected].join(',')})`
  );
}

// NC3: Zero active open tension loops (0 active, >0 superseded + >0 pure-supersedes) AND !srvNode && activeCortexTensions===0
{
  const { api } = createMockHarness();
  const g = {
    version: 2, format: 'OM4D02', crc_ok: true,
    nodes: [
      { id: 1, slug: 'n:old', title: 'Old Node', kind: 'note', x: 0, y: 0, z: 1, t: 10, disposition: 'SUPERSEDED', epistemic_state: 'INFERRED' },
      { id: 2, slug: 'n:new', title: 'New Node', kind: 'note', x: 10, y: 0, z: 3, t: 20, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 3, slug: 'n:cur', title: 'Cur Node', kind: 'note', x: 20, y: 0, z: 2, t: 30, disposition: 'ACTIVE', epistemic_state: 'MEASURED' }
    ],
    edges: [
      { src: 1, dst: 2, rel: 'contradicts', weight: 900, holonomy: 2, t: 15, disposition: 'SUPERSEDED' },
      { src: 2, dst: 1, rel: 'supports', weight: 900, holonomy: 0, t: 20, disposition: 'ACTIVE' },
      { src: 2, dst: 3, rel: 'supersedes', weight: 900, holonomy: 1, t: 25, disposition: 'ACTIVE' },
      { src: 3, dst: 2, rel: 'supports', weight: 900, holonomy: 0, t: 30, disposition: 'ACTIVE' }
    ],
    hyperedges: []
  };
  const h = {
    loops: [
      { kind: '2-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 2], edges: [g.edges[0], g.edges[1]] },
      { kind: '2-cycle', holonomy: 1, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [2, 3], edges: [g.edges[2], g.edges[3]] }
    ],
    tensions: [g.edges[0]]
  };
  let threw = false;
  let hasBadText = false;
  let s = null;
  try {
    s = loadSlab(api, g, h);
    for (const p of s.patterns) {
      const txt = patText(p);
      if (/\bNaN\b|\bundefined\b/.test(txt)) hasBadText = true;
      p.buildScene();
    }
  } catch (err) {
    threw = true;
    console.error(err);
  }
  assert(!threw && !hasBadText, 'NC3: 0 active open tension loops (>0 superseded/pure-supersedes) yields zero NaN/undefined/errors');

  const p4nc3 = s && s.patterns.find(p => p.id === 'split-brain-cortex');
  const p4nc3Txt = p4nc3 ? patText(p4nc3) : '';
  assert(
    !!p4nc3 &&
    p4nc3.sev !== 'sev-crit' &&
    !/0 Active Tension/i.test(p4nc3Txt) &&
    !/unresolved:\s*\./i.test(p4nc3Txt),
    `NC3-P4: !srvNode && activeCortexTensions===0 does NOT emit sev-crit, "0 Active Tensions", or "unresolved: ." (sev=${p4nc3 ? p4nc3.sev : 'missing'})`
  );
}

// NC4: Injected active contradiction on cortex:srv-18080 MUST surface active alert in Pattern 4
{
  const { api } = createMockHarness();
  const g = {
    version: 2, format: 'OM4D02', crc_ok: true,
    nodes: [
      { id: 1, slug: 'cortex:srv-18080', title: 'Cortex Server 18080', kind: 'repo', x: 0, y: 0, z: 2, t: 10, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 2, slug: 'adr:0022', title: 'ADR 0022 Pure-OM-2', kind: 'repo', x: -10, y: 0, z: 3, t: 20, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 3, slug: 'repo:cortex', title: 'Pure-OM-2 Cortex', kind: 'repo', x: -20, y: 0, z: 3, t: 30, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 4, slug: 'cortex:omega-brain', title: 'Omega Brain', kind: 'cortex-circuit', x: -30, y: 0, z: 2, t: 40, disposition: 'ACTIVE', epistemic_state: 'MEASURED' }
    ],
    edges: [
      { src: 1, dst: 2, rel: 'contradicts', weight: 950, holonomy: 2, t: 50, disposition: 'ACTIVE' },
      { src: 2, dst: 1, rel: 'supports', weight: 800, holonomy: 0, t: 50, disposition: 'ACTIVE' }
    ],
    hyperedges: []
  };
  const h = {
    loops: [{ kind: '2-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 2], edges: g.edges }],
    tensions: [g.edges[0]]
  };
  const s = loadSlab(api, g, h);
  const p4nc = s.patterns.find(p => p.id === 'split-brain-cortex');
  const s4nc = p4nc.buildScene();
  const txt = patText(p4nc);
  assert(
    p4nc && (p4nc.sev === 'sev-crit' || p4nc.sev === 'sev-warn') &&
    /contradict|collision|split-brain|conflict/i.test(txt) &&
    s4nc.cards.some(c => String(c.accent || '').toLowerCase() === '#ef4444'),
    'NC4: injected active contradiction on cortex:srv-18080 surfaces active alert in Pattern 4'
  );
}

// NC5: Synthetic non-590 paper count (3 papers) & clean session fixture for Pattern 6 + Pattern 7
{
  const { api } = createMockHarness();
  const g = {
    version: 2, format: 'OM4D02', crc_ok: true,
    nodes: [
      { id: 1, slug: 'paper:paper1', title: 'Synthetic Paper Alpha Welch RNS', kind: 'paper', x: 0, y: 0, z: 3, t: 10, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 2, slug: 'paper:paper2', title: 'Synthetic Paper Beta Timeless Lightcone', kind: 'paper', x: 10, y: 0, z: 3, t: 20, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 3, slug: 'paper:paper3', title: 'Synthetic Paper Gamma Entropy Bound', kind: 'paper', x: 20, y: 0, z: 2, t: 30, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 4, slug: 'session:agy-clean-1', title: 'AGY Clean Session One', kind: 'receipt', x: 30, y: 0, z: 2, t: 40, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 5, slug: 'repo:clean-hub', title: 'Clean Shared Hub', kind: 'repo', x: 40, y: 0, z: 3, t: 50, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' }
    ],
    edges: [
      { src: 1, dst: 5, rel: 'supports', weight: 900, holonomy: 0, t: 45, disposition: 'ACTIVE' },
      { src: 2, dst: 5, rel: 'supports', weight: 900, holonomy: 0, t: 46, disposition: 'ACTIVE' },
      { src: 3, dst: 5, rel: 'supports', weight: 900, holonomy: 0, t: 47, disposition: 'ACTIVE' },
      { src: 4, dst: 5, rel: 'supports', weight: 900, holonomy: 0, t: 48, disposition: 'ACTIVE' }
    ],
    hyperedges: []
  };
  const s = loadSlab(api, g, { loops: [], tensions: [] });
  const p6nc5 = s.patterns.find(p => p.id === 'today-session-convergence');
  const p7nc5 = s.patterns.find(p => p.id === 'hidden-missing-links');
  const p6Txt = patText(p6nc5);
  const p7Txt = patText(p7nc5);
  assert(
    !/2026-12-12|7 Zenodo DOIs|ADR 0047 vs OM_WAIST_V1|651 Dynamic Ideas|262\.8 GB/i.test(p6Txt),
    'NC5-P6: synthetic fixture without those node titles never injects 2026-12-12 / 7 Zenodo DOIs / ADR 0047 vs OM_WAIST_V1 / 651 Dynamic Ideas / 262.8 GB'
  );
  assert(
    /\b3\s+(?:Principia\s+)?papers\b/i.test(p7Txt) && !/\b590\b/.test(p7Txt),
    'NC5-P7: synthetic 3-paper fixture reports 3 papers dynamically and NOT hardcoded 590'
  );
}

// NC6-P7: Pattern 7 distinguishes audited lexical homonyms from genuinely unreviewed TF-IDF candidates
{
  const mkGraph = withAudit => {
    const nodes = [
      { id: 1, slug: 'paper:syn1', title: 'Synthetic RareAlpha RareBeta Lattice Homonym', kind: 'paper', x: 0, y: 0, z: 3, t: 10, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 2, slug: 'cortex:m1-syn', title: 'Synthetic RareAlpha RareBeta Circuit Target', kind: 'cortex-circuit', x: 10, y: 0, z: 3, t: 20, disposition: 'ACTIVE', epistemic_state: 'MEASURED' }
    ];
    for (let i = 3; i <= 30; i++) {
      nodes.push({ id: i, slug: `note:pad${i}`, title: `Unrelated Background Padding Topic${i}`, kind: 'note', x: i * 5, y: 0, z: 2, t: 10 + i, disposition: 'ACTIVE', epistemic_state: 'MEASURED' });
    }
    const edges = [];
    for (let i = 1; i < 30; i++) {
      if (i === 1) continue;
      edges.push({ src: 3, dst: i, rel: 'supports', weight: 900, holonomy: 0, t: 40, disposition: 'ACTIVE' });
    }
    edges.push({ src: 1, dst: 3, rel: 'supports', weight: 900, holonomy: 0, t: 40, disposition: 'ACTIVE' });
    if (withAudit) {
      nodes.push({
        id: 31, slug: 'receipt:syn-homonym', title: 'Synthetic Homonym Audit', kind: 'receipt',
        x: 20, y: 0, z: 2, t: 50, disposition: 'ACTIVE', epistemic_state: 'MEASURED',
        metric: 'homonym_reject=paper:syn1|cortex:m1-syn'
      });
      edges.push({ src: 3, dst: 31, rel: 'supports', weight: 900, holonomy: 0, t: 50, disposition: 'ACTIVE' });
    }
    return { version: 2, format: 'OM4D02', crc_ok: true, nodes, edges, hyperedges: [] };
  };
  const hUn = createMockHarness();
  const sUn = loadSlab(hUn.api, mkGraph(false), { loops: [], tensions: [] });
  const p7Un = sUn.patterns.find(p => p.id === 'hidden-missing-links');
  const scUn = p7Un.buildScene();
  assert(
    scUn.links.filter(l => l.rel === 'ai-match').length === 1 && /1 unreviewed/i.test(patText(p7Un)),
    'NC6-P7a: unreviewed TF-IDF candidate surfaces as 1 gold dashed ai-match link when not audited'
  );
  const hAu = createMockHarness();
  const sAu = loadSlab(hAu.api, mkGraph(true), { loops: [], tensions: [] });
  const p7Au = sAu.patterns.find(p => p.id === 'hidden-missing-links');
  const scAu = p7Au.buildScene();
  assert(
    scAu.links.filter(l => l.rel === 'ai-match').length === 0 && /1 lexical-homonym false positive audited & rejected/i.test(patText(p7Au)),
    'NC6-P7b: audited lexical homonym receipt suppresses gold dashed ai-match link and reports 1 audited rejection'
  );
}

// REG1: focusLoop(origIdx) on >75 pure-supersedes + >75 active loops under keystones lens preserves focusedLoopIdx === origIdx
{
  const { api } = createMockHarness();
  const nodes = [];
  const edges = [];
  const loops = [];
  const tensions = [];
  let nid = 1;
  // Create 80 pure supersedes loops first (indices 0..79)
  for (let i = 0; i < 80; i++) {
    const a = nid++, b = nid++;
    nodes.push({ id: a, slug: `sup:a${i}`, title: `Sup A${i}`, kind: 'note', x: i * 5, y: 0, z: 1, t: 10 + i, disposition: 'SUPERSEDED', epistemic_state: 'INFERRED' });
    nodes.push({ id: b, slug: `sup:b${i}`, title: `Sup B${i}`, kind: 'note', x: i * 5, y: 10, z: 2, t: 11 + i, disposition: 'ACTIVE', epistemic_state: 'MEASURED' });
    const e1 = { src: a, dst: b, rel: 'supersedes', weight: 900, holonomy: 1, t: 12 + i, disposition: 'ACTIVE' };
    const e2 = { src: b, dst: a, rel: 'supports', weight: 900, holonomy: 0, t: 12 + i, disposition: 'ACTIVE' };
    edges.push(e1, e2);
    loops.push({ kind: '2-cycle', holonomy: 1, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [a, b], edges: [e1, e2] });
  }
  // Create 80 active open tension loops after them (indices 80..159), using non-keystone nodes so applyLens('backbone', false) is triggered
  for (let i = 0; i < 80; i++) {
    const a = nid++, b = nid++;
    // Keep degree low (=2) and >6 nodes in strategy domain so later ones are NOT in keystones (cap=6)
    nodes.push({ id: a, slug: `act:a${i}`, title: `Active A${i}`, kind: 'idea', x: i * 5, y: 20, z: 1, t: 100 + i, disposition: 'ACTIVE', epistemic_state: 'INFERRED' });
    nodes.push({ id: b, slug: `act:b${i}`, title: `Active B${i}`, kind: 'idea', x: i * 5, y: 30, z: 1, t: 101 + i, disposition: 'ACTIVE', epistemic_state: 'INFERRED' });
    const e1 = { src: a, dst: b, rel: 'contradicts', weight: 950, holonomy: 2, t: 102 + i, disposition: 'ACTIVE' };
    const e2 = { src: b, dst: a, rel: 'supports', weight: 900, holonomy: 0, t: 102 + i, disposition: 'ACTIVE' };
    edges.push(e1, e2);
    tensions.push(e1);
    loops.push({ kind: '2-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [a, b], edges: [e1, e2] });
  }
  const s = loadSlab(api, { version: 2, format: 'OM4D02', crc_ok: true, nodes, edges, hyperedges: [] }, { loops, tensions });
  // Ensure default keystones lens (and confirm target loop at origIdx=150 has nodes outside keystones)
  api.setViewMode('patterns', false);
  api.applyLens('keystones', false);
  const targetOrigIdx = 150;
  const targetNodes = loops[targetOrigIdx].nodes;
  const outsideKeystones = targetNodes.some(id => !s.visibleIds.has(id));
  api.focusLoop(targetOrigIdx);
  assert(
    outsideKeystones && s.focusedLoopIdx === targetOrigIdx,
    `REG1: focusLoop(${targetOrigIdx}) under keystones lens (outsideKeystones=${outsideKeystones}) preserves state.focusedLoopIdx=${s.focusedLoopIdx}`
  );
}

// REG2: Pattern 1 buildScene() when a 0-direct-tension hub's covered loop endpoints are ALREADY in rightNodes still emits a link
{
  const { api } = createMockHarness();
  const g = {
    version: 2, format: 'OM4D02', crc_ok: true,
    nodes: [
      { id: 1, slug: 'repo:hub1', title: 'Hub One (0 direct tensions)', kind: 'repo', x: 0, y: 0, z: 3, t: 10, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 10, slug: 'repo:hub2', title: 'Hub Two (0 direct tensions)', kind: 'repo', x: 10, y: 0, z: 3, t: 10, disposition: 'ACTIVE', epistemic_state: 'FORMALLY_PROVED' },
      { id: 2, slug: 'n:t2', title: 'Tension Node 2', kind: 'note', x: 20, y: 0, z: 2, t: 20, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 3, slug: 'n:t3', title: 'Tension Node 3', kind: 'note', x: 30, y: 0, z: 2, t: 21, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 4, slug: 'n:t4', title: 'Tension Node 4', kind: 'note', x: 40, y: 0, z: 2, t: 22, disposition: 'ACTIVE', epistemic_state: 'MEASURED' },
      { id: 5, slug: 'n:t5', title: 'Tension Node 5', kind: 'note', x: 50, y: 0, z: 2, t: 23, disposition: 'ACTIVE', epistemic_state: 'MEASURED' }
    ],
    edges: [
      // Loop A: [1, 2, 3]
      { src: 1, dst: 2, rel: 'supports', weight: 900, holonomy: 0, t: 20, disposition: 'ACTIVE' },
      { src: 2, dst: 3, rel: 'contradicts', weight: 950, holonomy: 2, t: 21, disposition: 'ACTIVE' },
      { src: 3, dst: 1, rel: 'supports', weight: 900, holonomy: 0, t: 22, disposition: 'ACTIVE' },
      // Loop B: [1, 4, 5]
      { src: 1, dst: 4, rel: 'supports', weight: 900, holonomy: 0, t: 23, disposition: 'ACTIVE' },
      { src: 4, dst: 5, rel: 'contradicts', weight: 950, holonomy: 2, t: 24, disposition: 'ACTIVE' },
      { src: 5, dst: 1, rel: 'supports', weight: 900, holonomy: 0, t: 25, disposition: 'ACTIVE' },
      // Loop C: [10, 2, 4] (shares tension endpoints 2 & 4 already placed in rightNodes by hub1!)
      { src: 10, dst: 2, rel: 'supports', weight: 900, holonomy: 0, t: 26, disposition: 'ACTIVE' },
      { src: 2, dst: 4, rel: 'contradicts', weight: 950, holonomy: 2, t: 27, disposition: 'ACTIVE' },
      { src: 4, dst: 10, rel: 'supports', weight: 900, holonomy: 0, t: 28, disposition: 'ACTIVE' }
    ],
    hyperedges: []
  };
  const h = {
    loops: [
      { kind: '3-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 2, 3], edges: g.edges.slice(0, 3) },
      { kind: '3-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [1, 4, 5], edges: g.edges.slice(3, 6) },
      { kind: '3-cycle', holonomy: 2, disposition: 'INVESTIGATION_CANDIDATE', validated_contradiction: false, nodes: [10, 2, 4], edges: g.edges.slice(6, 9) }
    ],
    tensions: [g.edges[1], g.edges[4], g.edges[7]]
  };
  const s = loadSlab(api, g, h);
  const p1reg = s.patterns.find(p => p.id === 'leverage-hitting-set');
  const sc = p1reg.buildScene();
  const hub2Links = sc.links.filter(l => l.src === 10 || l.dst === 10);
  assert(
    hub2Links.length > 0,
    `REG2: Pattern 1 buildScene() emits link(s) for 0-direct-tension hub even when covered loop endpoints are already in rightNodes (links=${hub2Links.length})`
  );
}

console.log(`SUMMARY: PASS=${pass} FAIL=${fail}`);
process.exit(fail === 0 ? 0 : 1);
EOF

set +e
node "$TMPD/runner.js" "$TMPD"
RC=$?
set -e

if [ "$RC" -eq 0 ] && [ "$FAIL" -eq 0 ]; then
  printf 'ALL CHECKS PASSED (curl=%d, node runner ok)\n' "$PASS"
  exit 0
else
  printf 'FAILED (curl_pass=%d, curl_fail=%d, node_rc=%d)\n' "$PASS" "$FAIL" "$RC" >&2
  exit 1
fi
