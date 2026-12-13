// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Independent browser acceptance test. The native CLI owns every calculation.
const {chromium} = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const origin = new URL(process.env.OM4D_URL || 'http://127.0.0.1:18140').origin;
const shots = process.env.OM4D_SCREENSHOTS;
async function check(browser) {
  const ctx = await browser.newContext({permissions:['clipboard-read','clipboard-write'],
    viewport:{width:1440,height:900},acceptDownloads:true});
  const page = await ctx.newPage();
  const errors = [];
  const dialog = page.locator('#collider-dialog');
  const body = page.locator('#collider-body');
  const button = page.locator('#pb-prompt .run-collider');
  const text = () => body.innerText();
  const choose = async scope => page.locator('#collider-tabs [data-scope="'+scope+'"]').click();
  const shot = async name => {
    if (shots) await dialog.screenshot({path:path.join(shots, name+'.png')});
  };
  let intercept = 'pass';
  await page.route('**/*', async route => {
    const r = route.request(), url = new URL(r.url());
    if (url.origin !== origin || r.method() !== 'GET') {
      errors.push(r.method()+' '+url.pathname);
      return route.abort();
    }
    if (url.pathname === '/api/discovery' && intercept !== 'pass') {
      if (intercept === 'absent') return route.fulfill({status:503,body:'{}'});
      const result = await route.fetch();
      const payload = await result.json();
      payload.snapshot.crc32c = 'wrong-snapshot';
      return route.fulfill({json:payload});
    }
    return route.continue();
  });
  page.on('pageerror', err => errors.push(err.message));
  page.setDefaultTimeout(10000);
  const local = fs.readFileSync(path.join(__dirname,'../ui/index.html'));
  const response = await page.goto(origin+'/?pattern=leverage-hitting-set');
  assert.equal(Buffer.compare(await response.body(),local),0);
  const request = page.waitForResponse(origin+'/api/discovery');
  await button.click();
  const raw = await (await request).body();
  const report = JSON.parse(raw);
  assert.equal(report.schema,'OM4D02_DISCOVERY_V1');
  await page.locator('#collider-footer').waitFor();
  assert((await dialog.innerText()).includes(report.snapshot.sha256));
  const active = report.active;
  if (active.shortest_walk) {
    const rows = body.locator('li');
    assert.equal(await rows.count(),active.shortest_walk.length);
    for (const [index, edge] of active.shortest_walk.entries()) {
      const id = await rows.nth(index).locator('span').first().textContent();
      assert.equal(Number(id.replace('−','-')), edge);
    }
    assert((await text()).includes(String(active.shortest_nonzero)+' edges'));
  }
  await shot('collider-live');
  await page.locator('#collider-prompt .prompt-copy').click();
  const value = await page.evaluate(()=>navigator.clipboard.readText());
  assert(value.includes(report.snapshot.sha256));
  assert(value.includes('signed_walk = '+JSON.stringify(active.shortest_walk)));
  if (active.height_certificate && active.shortest_walk) {
    const cert = active.height_certificate;
    assert.equal(cert.lower_bound, active.shortest_nonzero);
    assert.equal(cert.heights.length, report.snapshot.nodes);
    assert((await text()).includes('lower bound is '+cert.lower_bound+' steps'));
    assert(value.includes('certificate_edge = '+cert.edge));
    assert(value.includes('length_lower_bound = '+cert.lower_bound));
  }
  assert.match(value,/INVESTIGATION_CANDIDATE/);
  assert.match(value,/Investigate read-only/);
  assert(value.includes('leverage-hitting-set'));
  const download = page.waitForEvent('download');
  await page.locator('#collider-save').click();
  const d = await download;
  assert.equal(Buffer.compare(raw,fs.readFileSync(await d.path())),0);
  await page.locator('#collider-prompt .prompt-preview').click();
  assert.equal(await page.locator('#prompt-text').inputValue(),value);
  await page.locator('#prompt-close').click();
  await choose('evidence');
  assert((await text()).includes(String(report.evidence.edges)));
  await choose('all');
  assert((await text()).includes(String(report.all.edges)));
  await choose('signs');
  assert.equal(await body.locator('pre').count(),2);
  await shot('collider-signs');
  await page.keyboard.press('Escape');
  assert.equal(await dialog.isVisible(),false);
  console.log('PASS report, signed walk, all scopes, exact clipboard, preview and byte-identical download');
  await page.goto(origin+'/?pattern=universal-decoupling-motif');
  await button.click();
  await page.locator('#collider-tabs [data-scope="signs"][aria-pressed=true]').waitFor();
  assert.match(await text(),/Pairwise cancellation/);
  await page.locator('#collider-prompt .prompt-copy').click();
  const signs = await page.evaluate(()=>navigator.clipboard.readText());
  assert(signs.includes('universal-decoupling-motif') && signs.includes('transfer = "UNTESTED"'));
  await page.locator('#collider-close').click();
  await page.locator('[data-tab=holonomy]').click();
  const rows = page.locator('#tension-themes-list .list-item');
  if (await rows.count()) {
    const first = rows.first();
    await page.locator('#conflict-filter').fill(await first.getAttribute('data-edge'));
    await first.locator('.run-collider').click();
    await page.locator('#collider-body .coll-selection').waitFor();
    assert.doesNotMatch(await text(),/ambiguous/);
    await page.locator('#collider-close').click();
  }
  await page.locator('#run-collider').click();
  await page.locator('#collider-prompt .prompt-copy').waitFor();
  await page.locator('#collider-close').click();
  console.log('PASS hypothesis and conflict-specific entry points');
  await page.goto(origin+'/?collider=active');
  await page.locator('#collider-footer').waitFor();
  await page.setViewportSize({width:390,height:844});
  await choose('signs');
  assert(await dialog.evaluate(d=>d.scrollWidth <= d.clientWidth));
  await shot('collider-narrow');
  await page.locator('#collider-close').click();
  await page.setViewportSize({width:1440,height:900});
  intercept = 'mismatch';
  await button.click();
  await body.getByText(/Snapshot mismatch/).waitFor();
  assert.equal(await page.locator('#collider-save').isVisible(),false);
  intercept = 'absent';
  await body.getByText('Retry').click();
  await body.getByText(/unavailable/).waitFor();
  assert.equal(await page.locator('#collider-prompt .prompt-copy').count(),0);
  intercept = 'pass';
  await body.getByText('Retry').click();
  await page.locator('#collider-footer').waitFor();
  if (report.active.shortest_walk) {
    await body.locator('li button').first().click();
    assert.equal(await dialog.isVisible(),false);
  }
  assert.deepEqual(errors,[]);
  console.log('PASS deep link, narrow screen, mismatched and unavailable snapshot, retry and node drilldown');
}
(async () => {
  const browser = await chromium.launch({channel:process.env.OM4D_BROWSER || 'chrome'});
  try {await check(browser);} finally {await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
