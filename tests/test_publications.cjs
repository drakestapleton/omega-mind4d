// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Chrome oracle for a configured, read-only catalog. All requests must be same-origin GETs.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {chromium} = require('playwright');
const origin = new URL(process.env.OM4D_URL || 'http://127.0.0.1:18140').origin;
const catalog = process.env.OM4D_LIBRARY;
const prefix = origin + '/?pattern=principia-loom-total-weave';
async function run(browser) {
  const context = await browser.newContext({permissions: ['clipboard-read','clipboard-write'],
    viewport: {width: 1440, height: 900}});
  const page = await context.newPage();
  page.setDefaultTimeout(10000);
  const errors = [];
  let stale = false;
  page.on('pageerror', e => errors.push(e.message));
  await page.route('**/*', async route => {
    const req = route.request(), u = new URL(req.url());
    if (req.method() !== 'GET' || u.origin !== origin) {
      errors.push(req.method() + ' ' + u.pathname);
      return route.abort();
    }
    if (stale && u.pathname === '/api/publications') {
      const response = await route.fetch();
      const report = await response.json();
      return route.fulfill({json:{...report, snapshot_crc32c:'wrong-snapshot'}});
    }
    return route.continue();
  });
  const get = async p => {
    const res = await context.request.get(origin + p);
    assert.equal(res.status(), 200, 'expected configured ' + p);
    return res.json();
  };
  const [report, graph, gaps] = await Promise.all(['/api/publications','/api/graph','/api/gaps'].map(get));
  assert.equal(report.schema, 'OM4D02_PUBLICATIONS_V1');
  assert.equal(report.snapshot_crc32c, graph.snapshot_crc32c);
  assert.match(report.catalog_crc32c, /^[a-f0-9]{8}$/);
  assert.equal(report.papers.length, report.catalog_papers);
  assert.equal(new Set(report.papers.map(p => p.doi)).size, report.papers.length);
  if (catalog) {
    const expected = JSON.parse(fs.readFileSync(catalog, 'utf8'));
    const fields = ({doi,id,omh08_x0,zenodo_omh08_x0}) => ({doi,id,omh08_x0,zenodo_omh08_x0});
    assert.deepEqual(report.papers.map(fields), expected.papers.map(fields));
  }
  const papers = graph.nodes.filter(n => n.kind === 'paper');
  const graphByDoi = new Map(papers.map(n => [n.source.split('|')[0].replace(/^doi:/, ''), n]));
  const strands = new Set(graph.nodes.filter(n => n.slug.startsWith('strand:')).map(n => n.id));
  const linked = new Set(graph.edges.filter(e => strands.has(e.dst)).map(e => e.src));
  const matched = new Set();
  for (const row of report.papers) {
    const node = graphByDoi.get(row.doi);
    assert.equal(row.node, node ? node.id : 0);
    assert.equal(!!row.woven, !!node && linked.has(node.id));
    if (node) matched.add(node.id);
    const x = node && node.source.match(/\|omh08:(0x[0-9a-f]{16})$/);
    assert.equal(row.graph_omh08_x0, x ? x[1] : undefined);
  }
  assert.equal(report.graph_papers, papers.length);
  assert.equal(report.graph_papers, gaps.summary.total_papers);
  assert.deepEqual(report.graph_only_nodes, papers.filter(n => !matched.has(n.id)).map(n => n.id));
  assert.equal(report.matched, matched.size);
  assert.equal(report.matched_woven, report.papers.filter(r => r.woven).length);
  assert.equal(report.missing_nodes, report.papers.filter(r => !r.node).length);
  assert.equal(report.graph_without_x0, report.papers.filter(r => r.node && !r.graph_omh08_x0).length);
  assert.equal(report.graph_x0_mismatches, report.papers.filter(r => r.graph_omh08_x0 && r.graph_omh08_x0 !== r.omh08_x0).length);
  const distinct = report.papers.filter(r => r.zenodo_omh08_x0 && r.zenodo_omh08_x0 !== r.omh08_x0);
  assert.equal(report.separate_releases, distinct.length);
  console.log('PASS catalog', report.catalog_papers, 'graph', papers.length, 'woven', report.matched_woven,
    'no node', report.missing_nodes, 'distinct versions', distinct.length, 'missing source x0', report.graph_without_x0);
  const sel = page.locator('#pb-paper');
  const preview = page.locator('#pb-prompt .prompt-preview');
  const copy = page.locator('#pb-prompt .prompt-copy');
  async function prompt() {
    await copy.click();
    await copy.filter({hasText:'Copied'}).waitFor();
    const clipboard = await page.evaluate(() => navigator.clipboard.readText());
    await preview.click();
    assert.equal(await page.locator('#prompt-text').inputValue(), clipboard);
    assert(clipboard.includes('GET ' + origin + '/api/publications'));
    assert(clipboard.includes(report.catalog_crc32c));
    assert(clipboard.includes(report.snapshot_crc32c));
    assert(!clipboard.includes('undefined'));
    if (await sel.inputValue()) {
      assert(await page.locator('#prompt-scope').isDisabled());
      assert(clipboard.includes('Investigate read-only.'));
    }
    await page.locator('#prompt-close').click();
    return clipboard;
  }
  await page.goto(prefix);
  await sel.waitFor();
  assert.equal(await sel.locator('option').count(), report.catalog_papers + 1);
  const whole = (await prompt()).split('\n').find(l => l.startsWith('catalog_check = '));
  const summary = JSON.parse(whole.slice('catalog_check = '.length));
  assert.deepEqual(summary.missing_node_dois, report.papers.filter(r => !r.node).map(r => r.doi));
  assert.deepEqual(summary.release_id_changes, distinct);
  // Exercise every selection, including shared printed numbers, without writing every prompt to the clipboard.
  const views = await page.evaluate(() => {
    const s = document.querySelector('#pb-paper');
    const out = [];
    for (const opt of s.options) {
      if (!opt.value) continue;
      s.value = opt.value;
      s.dispatchEvent(new Event('change'));
      document.querySelector('#pb-prompt .prompt-preview').click();
      const txt = document.querySelector('#prompt-text').value;
      const selected = txt.split('\n').find(l => l.startsWith('selection = '));
      if (!selected || !txt.includes('GET ' + location.origin + '/?pattern=principia-loom-total-weave&paper=' + opt.value))
        throw Error('selection link mismatch ' + opt.value);
      out.push(JSON.parse(selected.slice('selection = '.length)));
      document.querySelector('#prompt-close').click();
    }
    return out;
  });
  const byDoi = list => [...list].sort((a,b) => a.doi.localeCompare(b.doi));
  assert.deepEqual(byDoi(views), byDoi(report.papers));
  const examples = new Set([report.papers.find(r => !r.node && r.id.includes('om4d02')) || report.papers.find(r => !r.node),
    distinct[0], report.papers.find(r => r.node && !r.graph_omh08_x0), report.papers.find(r => r.woven && r.graph_omh08_x0)]);
  for (const row of examples) {
    if (!row) continue;
    const key = row.doi.split('.').pop();
    await sel.selectOption(key);
    const txt = await prompt();
    assert(txt.includes('selection = ' + JSON.stringify(row)));
    const link = await page.locator('#pb-publications .pub-links a').last().getAttribute('href');
    assert.equal(new URL(link, origin).href, prefix + '&paper=' + key);
    await page.goto(prefix + '&paper=' + key);
    await sel.waitFor();
    assert.equal(await sel.inputValue(), key);
    assert.equal(await prompt(), txt);
    if (process.env.OM4D_SCREENSHOTS) {
      await page.locator('#panel-node').evaluate(el => { el.scrollTop = 0; });
      await page.screenshot({path: process.env.OM4D_SCREENSHOTS + '/paper-' + key + '.png'});
    }
  }
  console.log('PASS all', views.length, 'paper prompts, clipboard, previews and links');
  await page.goto(prefix + '&paper=absent');
  await sel.waitFor();
  assert(await copy.isHidden());
  await sel.selectOption('');
  assert(await copy.isVisible());
  stale = true;
  await page.goto(prefix + '&paper=25169460');
  await page.locator('#pb-publications').getByText(/Graph only/).waitFor();
  assert(await copy.isHidden());
  assert.equal(await sel.count(), 0);
  assert(!(await page.locator('#pb-finding').innerText()).includes('609'));
  assert.deepEqual(errors, []);
  console.log('PASS unknown record and stale snapshot refused');
  await context.close();
}
(async () => {
  const browser = await chromium.launch({channel: process.env.OM4D_BROWSER || 'chrome'});
  try { await run(browser); } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
