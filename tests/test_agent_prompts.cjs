// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Independent Chrome oracle. Uses a fresh headless browser and GETs only.
// OM4D_PREVIEW=1 substitutes the working page while keeping the real APIs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');

const origin = new URL(process.env.OM4D_URL || 'http://127.0.0.1:18140').origin;
const local = fs.readFileSync(path.join(__dirname, '../ui/index.html'));
const preview = process.env.OM4D_PREVIEW === '1';
const shots = process.env.OM4D_SCREENSHOTS;

async function exercise(browser) {
  const context = await browser.newContext({permissions: ['clipboard-read', 'clipboard-write'],
    viewport: {width: 1440, height: 900}});
  const page = await context.newPage();
  page.setDefaultTimeout(6500);
  const errors = [];
  const requests = [];
  page.on('pageerror', err => errors.push(err.message));
  await page.route('**/*', route => {
    const r = route.request(), url = new URL(r.url());
    if (r.method() !== 'GET' || url.origin !== origin) {
      errors.push('unexpected request ' + r.method() + ' ' + url.pathname);
      return route.abort();
    }
    requests.push(url.pathname);
    if (preview && url.pathname === '/') return route.fulfill({body: local, contentType: 'text/html; charset=utf-8'});
    return route.continue();
  });
  const shot = async name => {
    if (shots) await page.screenshot({path: path.join(shots, name + '.png')});
  };
  const [response, graph, holonomy, gaps] = await Promise.all([
    page.goto(origin), page.waitForResponse(origin + '/api/graph').then(r => r.json()),
    page.waitForResponse(origin + '/api/holonomy').then(r => r.json()),
    page.waitForResponse(origin + '/api/gaps').then(r => r.json())
  ]);
  assert.equal(Buffer.compare(await response.body(), local), 0, 'served page differs from checkout');
  assert.equal(graph.crc_ok, true);
  assert.equal(gaps.crc_ok, true);
  assert.equal(graph.node_count, graph.nodes.length);
  assert.equal(graph.edge_count, graph.edges.length);
  assert.equal(graph.hyperedge_count, graph.hyperedges.length);
  assert.equal(gaps.summary.total_nodes, graph.node_count);
  assert.equal(gaps.summary.total_papers, graph.nodes.filter(n => n.kind === 'paper').length);
  assert.equal(gaps.summary.rejected_archive_nodes, graph.nodes.filter(n => n.disposition === 'REJECTED_ARCHIVE').length);
  console.log('PASS graph and gaps agree on', graph.node_count, 'nodes and', gaps.summary.total_papers, 'papers');
  const el = s => page.locator(s);
  const tab = name => el('[data-tab="' + name + '"]').click();
  const clip = () => page.evaluate(() => navigator.clipboard.readText());
  const text = () => el('#prompt-text').inputValue();
  const close = () => el('#prompt-close').click();
  async function copyAndPreview(host) {
    const button = host.locator('.prompt-copy');
    await button.click();
    await button.filter({hasText:'Copied'}).waitFor();
    const value = await clip();
    await host.locator('.prompt-preview').click();
    assert.equal(await text(), value, 'clipboard and preview diverged');
    assert(value.includes(graph.format) && value.includes(origin + '/api/'));
    assert(!value.includes('[object Object]') && !value.includes('undefined'));
    await close();
    return value;
  }
  await el('#pb-prompt .prompt-copy').waitFor();
  await el('#artisan-prompt .prompt-copy').waitFor({state:'attached'});
  const tasks = await el('#agent-prompts p').evaluateAll(rows => rows.map(row => row.id));
  assert.equal(new Set(tasks).size, tasks.length, 'ambiguous instruction keys');
  await page.waitForLoadState('networkidle');
  const before = requests.length;
  const patterns = el('.pat-btn');
  const prompts = new Set();
  const captured = {patterns: [], open: []};
  for (const btn of await patterns.all()) {
    await btn.click();
    const value = await copyAndPreview(el('#pb-prompt'));
    assert(value.includes(JSON.stringify(await el('#pb-title').textContent())));
    assert(value.includes(JSON.stringify(await el('#pb-finding').textContent())));
    assert(value.includes(JSON.stringify(await el('#pb-action').textContent())));
    const instruction = value.split('\n')[1];
    if (value.includes('pattern = "om3-om4-gap-radar"')) {
      assert(instruction.includes('M13_TRANSFER_CHANGES.tsv') &&
        instruction.includes('frozen and parent') && instruction.includes('Keep promotion blocked'),
        'gap prompt must preserve the individual transfer gate');
    }
    if (value.includes('pattern = "weight-surgery-ancestry"')) {
      assert(instruction.includes('proof term') && instruction.includes('negative control'),
        'require direct proof evidence');
    }
    prompts.add(instruction);
    captured.patterns.push(value);
  }
  assert(prompts.size > 0 && prompts.size === await patterns.count(), 'each pattern has its own instruction');
  await patterns.first().click();
  await shot('pattern');
  await el('#pb-prompt .prompt-preview').click();
  await shot('preview');
  await el('#prompt-scope').check();
  assert.match(await text(), /Investigate read-only/);
  assert.doesNotMatch(await text(), /make the smallest reversible fix/);
  await el('#prompt-confirm').click();
  await el('#prompt-status').filter({hasText:'Copied'}).waitFor();
  assert.equal(await clip(), await text());
  await page.keyboard.press('Escape');
  await el('#prompt-dialog').waitFor({state:'hidden'});
  console.log('PASS', prompts.size, 'distinct patterns, exact clipboard and read-only override');

  await tab('holonomy');
  const groups = el('#tension-themes-list .theme-group');
  for (const group of await groups.all()) {
    if (!await group.locator('.theme-body').isVisible()) await group.locator('.theme-head').click();
  }
  const edges = el('#tension-themes-list .list-item');
  assert.equal(await edges.count(), holonomy.tensions.length);
  const seen = new Set();
  let sample;
  for (const item of await edges.all()) {
    const hist = !await item.evaluate(row => row.classList.contains('tension'));
    const value = await copyAndPreview(item);
    const edge = JSON.parse(value.split('\nedge = ')[1]);
    assert(holonomy.tensions.some(e => e.src === edge.src && e.dst === edge.dst &&
      e.rel === edge.rel && e.prov === edge.prov && e.metric === (edge.metric || '')));
    for (const id of [edge.src, edge.dst]) assert(value.includes(graph.nodes.find(n => n.id === id).slug));
    if (hist) assert.match(value, /Investigate read-only/);
    else {
      assert.match(value, /make the smallest reversible fix/);
      captured.open.push(value);
    }
    if (!hist && edge.metric === 'POSITIVE_CE_DELTA') {
      assert.match(value, /safe chord/);
      const dest = graph.nodes.find(n => n.id === edge.dst);
      assert(value.includes(dest.metric) && (await item.textContent()).includes(dest.metric));
      await shot('queue');
    }
    if (!hist && (!sample || edge.metric === 'POSITIVE_CE_DELTA')) sample = {value, edge};
    assert(await el('#panel-holonomy').isVisible(), 'copy must not open the source node');
    seen.add(value);
  }
  assert.equal(seen.size, holonomy.tensions.length);
  const loops = el('#holo-loops-list .list-item');
  assert.equal(await loops.count(), holonomy.loops.length);
  const loop = await copyAndPreview(loops.last());
  assert.match(loop, /INVESTIGATION_CANDIDATE/);
  assert.match(loop, /validated_contradiction = false/);
  assert.match(loop, /Investigate read-only/);
  const number = Number(loop.match(/Z_4 loop #(\d+)/)[1]);
  for (const e of holonomy.loops[number - 1].edges) assert(loop.includes(JSON.stringify(e.prov)));
  const hes = el('#hyperedges-list .list-item');
  assert.equal(await hes.count(), graph.hyperedges.length);
  const joint = await copyAndPreview(hes.first());
  for (const slug of graph.hyperedges[0].member_slugs) assert(joint.includes(slug));
  // Compare every ordered loop and complete member set, including rows below the old cutoff.
  const previews = list => list.evaluateAll(rows => rows.map(row => {
    row.querySelector('.prompt-preview').click();
    const value = document.querySelector('#prompt-text').value;
    document.querySelector('#prompt-close').click();
    return value;
  }));
  const field = (s, key) => JSON.parse(s.split('\n' + key + ' = ')[1].split('\n')[0]);
  const ids = new Map(graph.nodes.map(n => [n.id, '#' + n.id + ' ' + n.slug]));
  const checked = new Set();
  for (const value of await previews(loops)) {
    const index = Number(value.match(/Z_4 loop #(\d+)/)[1]) - 1;
    const lp = holonomy.loops[index];
    assert.deepEqual(field(value, 'traversal'), lp.nodes.map(id => ids.get(id)));
    const identity = ({src, dst, rel, holonomy, prov}) => [src, dst, rel, holonomy, prov || null];
    assert.deepEqual(field(value, 'edges').map(identity), lp.edges.map(identity));
    assert.match(value, /Investigate read-only/);
    checked.add(index);
  }
  assert.equal(checked.size, holonomy.loops.length);
  const joints = await previews(hes);
  for (const [i, he] of graph.hyperedges.entries()) {
    assert.deepEqual(field(joints[i], 'members'), he.members.map(id => ids.get(id)));
    assert(joints[i].includes(he.slug));
  }
  const search = el('#conflict-filter');
  const src = holonomy.tensions[0].src;
  await search.fill('#' + src);
  assert.equal(await el('#tension-themes-list .list-item:visible').count(),
    holonomy.tensions.filter(e => e.src === src || e.dst === src).length);
  await search.fill('loop #' + number);
  assert.equal(await el('#panel-holonomy .list-item:visible').count(), 1);
  assert.equal(await copyAndPreview(el('#holo-loops-list .list-item:visible')), loop);
  await search.fill('no-match-in-this-graph-9b8fe5');
  assert.equal(await el('#conflict-count').textContent(), 'No matching items');
  await el('#btn-clear-loop').click();
  assert.equal(await search.inputValue(), '');
  assert.equal(await el('#panel-holonomy .list-item[hidden]').count(), 0);
  assert.equal(requests.length, before, 'copy or preview made a network request');
  await hes.first().locator('.li-head').click();
  assert.equal(await copyAndPreview(el('#nd-prompt')), joint);
  await el('#nd-he-list .list-item').first().click();
  const chosen = await copyAndPreview(el('#nd-prompt'));
  assert(chosen.includes(graph.hyperedges[0].member_slugs[0]));
  await el('#btn-impact').click();
  assert.match(await copyAndPreview(el('#impact-prompt')), /What-if impact/);
  await el('#btn-back-digest').click();
  assert(await el('#pb-prompt').isVisible());
  console.log('PASS', seen.size, 'conflicts,', checked.size, 'ordered loops,', joints.length, 'member sets, filter, node and impact');

  await tab('path');
  await el('#example-paths .list-item').first().click();
  const chain = await copyAndPreview(el('#path-result-box'));
  assert.match(chain, /traversal = /);
  assert.match(chain, /edges = /);
  await el('#btn-clear-path').click();
  assert.equal(await el('#path-result-box .prompt-copy').count(), 0);
  await tab('artisan');
  await el('[data-preset=chord]').click();
  const measured = await copyAndPreview(el('#artisan-prompt'));
  assert.match(measured, /"delta_ce"/);
  await el('[data-preset=unmeasured]').click();
  const unmeasured = await copyAndPreview(el('#artisan-prompt'));
  assert.match(unmeasured, /UNMEASURED/);
  assert.match(unmeasured, /measurement = null/);
  assert.doesNotMatch(unmeasured, /"delta_ce"/);
  console.log('PASS path, reset, measured and unmeasured Artisan prompts');

  // A browser may withhold the clipboard entirely or deny a write after the click.
  for (const denied of [false, true]) {
    await page.evaluate(deny => Object.defineProperty(navigator, 'clipboard', {configurable:true,
      value: deny ? {writeText: () => Promise.reject(new Error('denied'))} : undefined}), denied);
    await el('#artisan-prompt .prompt-copy').click();
    await el('#prompt-dialog').waitFor();
    assert.equal(await text(), unmeasured);
    assert(await el('#prompt-text').evaluate(t => t.selectionStart === 0 && t.selectionEnd === t.value.length));
    assert(await el('#prompt-scope').isDisabled());
    await close();
  }
  console.log('PASS manual copy on absent and denied clipboard');
  if (sample) {
    const url = sample.value.split('\n').find(line => line.startsWith('GET ')).slice(4);
    assert(url.startsWith(origin + '/?tab=holonomy&find='));
    await page.goto(url);
    const row = el('#tension-themes-list .list-item:visible');
    await row.first().waitFor();
    assert.equal(await row.count(), 1);
    assert.equal(await el('#tension-themes-list .theme-head:visible .pill').textContent(), '1');
    assert.equal(await copyAndPreview(row), sample.value);
    await shot('filtered');
    await page.goto(origin + '/?select=' + sample.edge.src);
    const slug = graph.nodes.find(n => n.id === sample.edge.dst).slug;
    const same = el('#nd-conflict-list .list-item').filter({hasText:slug});
    assert.equal(await copyAndPreview(same), sample.value);
    console.log('PASS same prompt via conflict link, conflict list and source node');
  }
  const rejected = graph.nodes.find(n => n.disposition === 'REJECTED_ARCHIVE');
  if (rejected) {
    await page.goto(origin + '/?select=' + encodeURIComponent(rejected.slug));
    const record = await copyAndPreview(el('#nd-prompt'));
    assert.equal(field(record, 'node').slug, rejected.slug);
    assert.match(record, /Investigate read-only/);
    assert.doesNotMatch(record, /make the smallest reversible fix/);
    console.log('PASS archived node has a read-only prompt');
  }
  assert.deepEqual(errors, []);
  console.log('PASS zero unexpected requests or page errors');
  // Explicit opt-in only. Captures may contain private paths. Never store them as public fixtures.
  if (process.env.OM4D_CAPTURE === '1') {
    const dir = path.join(__dirname, '../build');
    fs.mkdirSync(dir, {recursive:true, mode:0o700});
    fs.writeFileSync(path.join(dir, 'clipboard.json'), JSON.stringify(captured), {mode:0o600});
  }
}

(async () => {
  const browser = await chromium.launch({channel: process.env.OM4D_BROWSER || 'chrome'});
  try { await exercise(browser); } finally { await browser.close(); }
})().catch(err => { console.error(err); process.exitCode = 1; });
