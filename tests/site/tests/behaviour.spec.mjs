// What the script does on top of the pages, which read in full without it.
import { test, expect } from '@playwright/test';
import { PAGES } from './pages.mjs';

test('"+N more" shows the rest of a card\'s tags, and "Fewer" folds them again', async ({ page }) => {
  await page.goto('');
  const card = page.locator('.card', { has: page.locator('[data-more]') }).first();
  const more = card.locator('[data-more]');
  const before = await card.locator('.tags .tag:visible').count();
  await more.click();
  await expect(more).toHaveAttribute('aria-expanded', 'true');
  expect(await card.locator('.tags .tag:visible').count()).toBeGreaterThan(before);
  await more.click();
  expect(await card.locator('.tags .tag:visible').count()).toBe(before);
});

test('search and category narrow the tools list and say how many are shown', async ({ page }) => {
  await page.goto('');
  await page.fill('#q', 'holeshot');
  await expect(page.locator('#count')).toHaveText(/^1 of \d+ tools$/);
  await page.fill('#q', '');
  await page.locator('#cat').selectOption('HUD');
  for (const c of await page.locator('.card:visible').all()) await expect(c).toHaveAttribute('data-cat', 'HUD');
  await expect(page.locator('.ghead:visible')).toHaveCount(1);
  await expect(page.locator('.ghead:visible')).toHaveAttribute('data-cat', 'HUD');
  await expect(page.locator('.ghead:visible a.anc')).toHaveAttribute('href', '#hud');
});

test('Clear is off until the list changes, then puts the search, filters, sort and address back', async ({ page }) => {
  await page.goto('?game=MX+Bikes');
  const clear = page.locator('#clear');
  await expect(clear).toBeEnabled();
  await page.fill('#q', 'holeshot');
  await page.locator('#sort').selectOption('score');
  await page.locator('#cat').selectOption('HUD');
  await clear.click();
  await expect(page.locator('#q')).toHaveValue('');
  await expect(page.locator('#sort')).toHaveValue('date');
  await expect(page.locator('#game')).toHaveValue('');
  await expect(page.locator('#cat')).toHaveValue('');
  await expect(page).not.toHaveURL(/\?/);
  await expect(page.locator('#count')).toHaveText(/^(\d+) of \1 tools$/);
  await expect(clear).toBeDisabled();
  await expect(page.locator('#q')).toBeFocused();
});

test('the tools list opens as one list, newest analysis first, each card naming its category, with or without the script', async ({ browser }) => {
  for (const javaScriptEnabled of [true, false]) {
    const page = await (await browser.newContext({ javaScriptEnabled })).newPage();
    await page.goto('');
    if (javaScriptEnabled) { await expect(page.locator('#sort')).toHaveValue('date'); await expect(page.locator('#cat')).toHaveValue(''); }
    await expect(page.locator('.ghead:visible')).toHaveCount(0);
    const late = await page.locator('#tools-grid > .card').evaluateAll(els => {
      for (let i = 1; i < els.length; i++) {
        const a = els[i - 1].dataset, b = els[i].dataset;
        const x = a.date + ' ' + a.added, y = b.date + ' ' + b.added;
        if (x < y || x === y && a.name > b.name) return b.name;
      }
      return null;
    });
    expect(late).toBeNull();
    const first = page.locator('.card').first();
    await expect(first.locator('.incat')).toBeVisible();
    await expect(first.locator('.incat')).toContainText(await first.getAttribute('data-cat'));
    await page.context().close();
  }
});

test('the home page opens on the search and the five newest analyses; a search, a filter or "All N tools" shows the list, Clear goes back', async ({ page }) => {
  await page.goto('');
  const rows = page.locator('#tools-grid > .card:visible'), total = await page.locator('#tools-grid > .card').count();
  await expect(page.locator('#newest')).toBeVisible();
  await expect(rows).toHaveCount(5);
  await expect(page.locator('#count')).toBeHidden();
  await page.fill('#q', 'holeshot');
  await expect(page.locator('#newest')).toBeHidden();
  await expect(page.locator('#count')).toHaveText(/^1 of \d+ tools$/);
  await page.locator('#clear').click();
  await expect(rows).toHaveCount(5);
  await page.locator('#all').click();
  await expect(rows).toHaveCount(total);
  await expect(page.locator('#all')).toBeHidden();
  await expect(page.locator('#clear')).toBeEnabled();
  await page.locator('#clear').click();
  await page.locator('#sort').selectOption('name');
  await expect(rows).toHaveCount(total);
});

test('without the script the home page lists every tool, and the newest-five heading and button stay hidden', async ({ browser }) => {
  const page = await (await browser.newContext({ javaScriptEnabled: false })).newPage();
  await page.goto('');
  await expect(page.locator('#tools-grid > .card:visible')).toHaveCount(await page.locator('#tools-grid > .card').count());
  await expect(page.locator('#newest')).toBeHidden();
  await expect(page.locator('#all')).toBeHidden();
  await page.context().close();
});

test('"All, by category" puts the category with the newest analysis first, and each tool newest first under its label', async ({ page }) => {
  await page.goto('?cat=grouped');
  await expect(page.locator('#cat')).toHaveValue('grouped');
  await expect(page.locator('.incat:visible')).toHaveCount(0);
  const late = await page.locator('#tools-grid > :visible').evaluateAll(els => {
    const when = e => e.dataset.date + ' ' + e.dataset.added;
    const newest = h => els.filter(e => !e.classList.contains('ghead') && e.dataset.cat === h.dataset.cat).map(when).sort().pop();
    let cat = null, prev = null, last = null;
    for (const e of els) {
      if (e.classList.contains('ghead')) {
        if (last !== null && newest(e) > last) return 'category ' + e.dataset.cat + ' after an older one';
        cat = e.dataset.cat; last = newest(e); prev = null; continue;
      }
      if (prev && (when(prev) < when(e) || when(prev) === when(e) && prev.dataset.name > e.dataset.name)) return e.dataset.name + ' in ' + cat;
      prev = e;
    }
    return null;
  });
  expect(late).toBeNull();
});

test('"All, by category" stays grouped whatever the sort, each tool under its own category', async ({ page }) => {
  await page.goto('');
  await page.locator('#cat').selectOption('grouped');
  await expect(page).toHaveURL(/\?cat=grouped$/);
  await page.locator('#sort').selectOption('score');
  const cats = await page.locator('#tools-grid > :visible').evaluateAll(els => {
    let cur = null; const seen = [];
    for (const e of els) {
      if (e.classList.contains('ghead')) { cur = e.dataset.cat; seen.push(cur); } else if (e.dataset.cat !== cur) return ['misplaced ' + e.dataset.name];
    }
    return seen;
  });
  expect(new Set(cats).size).toBe(cats.length);
  expect(cats.length).toBeGreaterThan(1);
});

test('the one list sorts every tool together; an old ?cat=all link opens it, and a link to a category label opens the list by category', async ({ page }) => {
  await page.goto('');
  await page.locator('#sort').selectOption('score');
  await expect(page.locator('.ghead:visible')).toHaveCount(0);
  await expect(page.locator('#count')).toHaveText(/^(\d+) of \1 tools$/);
  const scores = await page.locator('.card:visible').evaluateAll(els => els.map(e => e.dataset.score === '' ? -1 : +e.dataset.score));
  expect(scores).toEqual([...scores].sort((a, b) => b - a));
  await page.goto('?cat=all');
  await expect(page.locator('#cat')).toHaveValue('');
  await expect(page.locator('.ghead:visible')).toHaveCount(0);
  await page.goto('#hud');
  await expect(page.locator('#cat')).toHaveValue('grouped');
  await expect(page.locator('#hud')).toBeVisible();
});

test('Compare shows each answer as its mark, with the answer on hover and for screen readers', async ({ page }) => {
  await page.goto('compare/?c=holeshot-0.24.2,pitbox-3.0.4');
  const cell = page.locator('#cmp td:visible', { has: page.locator('.st') }).nth(2);
  await expect(cell.locator('.vd')).toHaveCount(0);
  const word = (await cell.locator('.vh').textContent()).trim();
  expect(await cell.locator('.st').getAttribute('title')).toMatch(new RegExp('^' + word.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '[:.]?'));
});

test('Compare shows only the picked tools, and only the differences when asked', async ({ page }) => {
  await page.goto('compare/?c=holeshot-0.24.2,pitbox-3.0.4');
  await expect(page.locator('#cmp tbody tr:not(.grp)').first().locator('td:visible')).toHaveCount(2);
  const all = await page.locator('#cmp tbody tr:visible').count();
  await page.locator('#diff').check();
  expect(await page.locator('#cmp tbody tr:visible').count()).toBeLessThan(all);
});

test('Compare switches between the scores and answers and the features, one column per tool, and only the differences when asked', async ({ page }) => {
  await page.goto('compare/?c=mxbmrp3-1.39.0,pitbox-3.1.0,pitbox-3.0.4');
  const rows = page.locator('#offer tbody tr:not(.grp)');
  await expect(page.locator('#cmp')).toBeVisible();  // the scores and answers first
  await expect(page.locator('#offer')).toBeHidden();
  await page.getByRole('button', { name: 'Features', exact: true }).click();
  await expect(page.locator('#cmp')).toBeHidden();
  await expect(page).toHaveURL(/show=features$/);  // the choice stays in the address, so it can be shared
  await page.reload();
  await expect(page.getByRole('button', { name: 'Features', exact: true })).toHaveAttribute('aria-pressed', 'true');
  await expect(rows.first().locator('td')).toHaveCount(2);  // Pitbox once, though two of its releases are picked
  await expect(rows.filter({ hasText: 'Discord status' })).toContainText('MX Bikes only');
  expect(await rows.evaluateAll((rs) => rs.every((r) => r.querySelector('.yes')))).toBe(true);  // no row that none of them has
  const all = await rows.count();
  await page.locator('#diff').check();
  expect(await rows.count()).toBeLessThan(all);
  expect(await rows.evaluateAll((rs) => rs.every((r) => r.querySelectorAll('.yes').length === 1))).toBe(true);
  await page.getByRole('button', { name: 'Scores and answers' }).click();
  await expect(page).not.toHaveURL(/show=/);
  await expect(page.locator('#cmp')).toBeVisible();
  await expect(page.locator('#offer')).toBeHidden();
  await page.goto('compare/?c=ak-bikes-wheel-fix-1.0,e10-wheel-fix-2026-11-16&show=features');  // the same features: a line says so
  await page.locator('#diff').check();
  await expect(page.locator('#offer tbody')).toHaveText('These tools are listed under the same features.');
  await page.setViewportSize({ width: 390, height: 800 });  // a phone scrolls the tools sideways, and the features stay on top of their ticks
  await page.goto('compare/?c=holeshot-0.25.0,maxhud-2.2.7,mxbmrp3-1.39.0,pitbox-3.1.0&show=features');
  await page.locator('#offer .tw').evaluate((w) => { w.scrollIntoView({ block: 'start' }); w.scrollLeft = 200; });
  expect(await rows.first().locator('th').evaluate((h) => {
    const b = h.getBoundingClientRect();
    return Array.from({ length: Math.floor(b.width) - 2 }, (_, i) => document.elementFromPoint(b.left + 1 + i, b.top + b.height / 2)).every((e) => h.contains(e));
  })).toBe(true);
});

test("Compare keeps the hint's line while picking, clears every pick, and keeps the tools' names in view", async ({ page }) => {
  await page.goto('compare/?c=holeshot-0.24.2,pitbox-3.0.4');
  const hint = page.locator('[data-cmp-hint]');
  await expect(hint).toBeVisible();
  const head = page.locator('#cmp thead th[data-c="holeshot-0.24.2"]');
  if (await head.isVisible()) {  // the phone layout has no head row: each cell names its tool
    await page.locator('#cmp tbody tr').nth(30).scrollIntoViewIfNeeded();
    const box = await head.boundingBox();
    expect(box.y).toBeGreaterThanOrEqual(0); expect(box.y).toBeLessThan(200);
  }
  await page.getByRole('button', { name: 'Clear' }).click();
  await expect(page.locator('#picker input[data-cmp]:checked')).toHaveCount(0);
  await expect(page.locator('#cmp')).toBeHidden();
  await expect(hint).toBeVisible();
  await expect(page.getByRole('button', { name: 'Clear' })).toBeDisabled();
  await expect(page).toHaveURL(/\/compare\/$/);
});

test("Compare's picker groups tools by category and opens a tool's earlier releases on request", async ({ page }) => {
  await page.goto('compare/');
  await expect(page.locator('#picker .pgrp .cat').first()).toBeVisible();
  const older = page.locator('#picker input[data-cmp="holeshot-0.24.0"]');
  await expect(older).toBeHidden();
  await page.getByRole('button', { name: /earlier releases of HoleShot HUD/ }).click();
  await expect(older).toBeVisible();
  // A shared link that picks an earlier release opens that tool's earlier releases by itself.
  await page.goto('compare/?c=holeshot-0.24.0,pitbox-3.0.4');
  await expect(page.locator('#picker input[data-cmp="holeshot-0.24.0"]')).toBeChecked();
  await page.locator('#picker').evaluate(d => { d.open = true; });
  await expect(page.locator('#picker input[data-cmp="holeshot-0.24.0"]')).toBeVisible();
});

test('a link to an answer opens the fold it sits in', async ({ page }) => {
  await page.goto('pitbox/#q-D3');
  await expect(page.locator('#a-data')).toHaveAttribute('open', '');
  await expect(page.locator('#q-D3')).toBeInViewport();
});

test('a card\'s "N not checked" on the tools list opens the answer it counts, as its tags do', async ({ page }) => {
  await page.goto('');
  await page.locator('#all').click();
  const nc = page.locator('#tools-grid .card .tags a.st.nc:visible').first();
  const href = await nc.getAttribute('href');
  expect(href).toMatch(/\/#q-[A-Z]+\d+$/);
  await nc.click();
  const id = href.split('#')[1];
  await expect(page.locator('#' + id)).toBeInViewport();
});

test('an address from the old one-page site goes to its page now', async ({ page }) => {
  await page.goto('#holeshot-0.24.0');
  await expect(page).toHaveURL(/\/holeshot\/0\.24\.0\/$/);
  await page.goto('#compare');
  await expect(page).toHaveURL(/\/compare\/$/);
});

test('every page has a link preview: a 1200 by 630 image that exists, and the title and text chat apps show', async ({ page, request }) => {
  for (const [, path] of PAGES) {
    await page.goto(path);
    const img = await page.locator('meta[property="og:image"]').getAttribute('content');
    // The site's own image, or a card's, which is also that card's image to embed (beside its badges).
    expect(img).toMatch(/^https:\/\/thomas4f\.github\.io\/mxb-facts\/(preview\/site|badge\/[a-z0-9-]+\/[\w.-]+-card)\.png\?v=[0-9a-f]{10}$/);
    // The image is served from this build: the same path under the test server.
    const res = await request.get(new URL(img).pathname.replace('/mxb-facts/', '/'));
    expect(res.ok()).toBeTruthy();
    const png = await res.body();
    expect([png.readUInt32BE(16), png.readUInt32BE(20)]).toEqual([1200, 630]);
    await expect(page.locator('meta[name="twitter:card"]')).toHaveAttribute('content', 'summary_large_image');
    expect(await page.locator('meta[property="og:title"]').getAttribute('content')).toBeTruthy();
    expect(await page.locator('meta[property="og:image:alt"]').getAttribute('content')).toBeTruthy();
  }
});

test('the claims open under T2 from their link', async ({ page }) => {
  await page.goto('pitbox/#says');
  await expect(page.locator('#says')).toHaveAttribute('open', '');
  expect(await page.locator('#a-transparency').getAttribute('open')).not.toBeNull();
});

test('every answer shows its mark\'s word, not only a colour or an icon', async ({ page }) => {
  await page.goto('pitbox/');
  const words = (await page.locator('[id^="q-"] .v .st').allTextContents()).map((w) => w.trim());
  expect(words.length).toBeGreaterThan(40);
  for (const w of words) expect(w).toMatch(/^(Good|Note|Concern|Major|Signs of malware|Off by default|On request|Not checked|Held back|Not allowed|Doesn't apply|Not asked yet)\b/);
});

test('the theme button is on screen on a phone', async ({ page }) => {
  await page.goto('');
  const b = await page.locator('[data-theme-toggle]').boundingBox();
  const w = page.viewportSize().width;
  expect(b.x).toBeGreaterThanOrEqual(0);
  expect(b.x + b.width).toBeLessThanOrEqual(w);
});

test('a copy button copies its block and shows a tick, with its words for screen readers', async ({ page, context }) => {
  await context.grantPermissions(['clipboard-read', 'clipboard-write']);
  await page.goto('pitbox/#author');
  const b = page.locator('[data-copy="prompt"]');
  await expect(b).toHaveAccessibleName('Copy');
  await b.click();
  await expect(b).toHaveClass(/done/);
  await expect(b).toHaveAccessibleName('Copied');
  await expect(page.locator('#say')).toHaveText('Copied');
  expect(await page.evaluate(() => navigator.clipboard.readText())).toContain('MXB Facts card for Pitbox');
  await expect(b).toHaveAccessibleName('Copy');
  await expect(b).not.toHaveClass(/done/);
});

test('a tool page\'s path opens the tools list filtered to its game and category', async ({ page }) => {
  await page.goto('pitbox/');
  await page.locator('.crumb a', { hasText: 'Mod managers' }).click();
  await expect(page.locator('#game')).toHaveValue('GP Bikes');
  await expect(page.locator('#cat')).toHaveValue('Mod managers');
  for (const c of await page.locator('.card:visible').all()) {
    await expect(c).toHaveAttribute('data-cat', 'Mod managers');
    await expect(c).toHaveAttribute('data-game', /GP Bikes/);
  }
  await page.locator('#cat').selectOption('');
  await expect(page).toHaveURL(/\?game=GP\+Bikes$/);
});

test('a section\'s link copies its address and leaves a fold as it was; following it opens the fold', async ({ page, context }) => {
  await context.grantPermissions(['clipboard-read', 'clipboard-write']);
  await page.goto('pitbox/');
  await page.locator('.anc[href="#limits"]').click();
  await expect(page).toHaveURL(/#limits$/);
  expect(await page.evaluate(() => navigator.clipboard.readText())).toMatch(/\/pitbox\/#limits$/);
  await page.locator('.anc[href="#a-data"]').click();
  expect(await page.locator('#a-data').getAttribute('open')).toBeNull();
  expect(await page.evaluate(() => navigator.clipboard.readText())).toMatch(/\/pitbox\/#a-data$/);
  await page.goto('pitbox/#q-D3');
  await page.locator('#q-D3 a.id').click();
  expect(await page.evaluate(() => navigator.clipboard.readText())).toMatch(/\/pitbox\/#q-D3$/);
});

test('each release in History opens to its changes since the release before it', async ({ page }) => {
  await page.goto('dirt-gear/1.2.0/');
  const own = page.locator('details[id="v-1.2.0"]');
  await own.locator('summary').click();
  await expect(own).toContainText('Changes since 1.1.1');
  const newer = page.locator('details[id="v-1.2.1"]');
  await expect(newer).not.toHaveAttribute('open', '');
  await newer.locator('summary').click();
  await expect(newer).toContainText('Changes since 1.2.0');
  await expect(newer.getByRole('link', { name: 'Open 1.2.1' })).toHaveAttribute('href', '../../dirt-gear/');
  await expect(page.locator('details[id="v-1.1.1"]')).toContainText('The first release of this tool analysed');
});

test('a tool page shows its name in the sticky header once its title scrolls away (wide screens)', async ({ page }, info) => {
  test.skip(info.project.name === 'phone', 'the header only sticks on wide screens');
  await page.goto('dirt-gear/');
  const here = page.locator('[data-here]');
  await expect(here).toBeHidden();
  await page.locator('#history').scrollIntoViewIfNeeded();
  await expect(here).toBeVisible();
  await expect(here).toContainText('Dirt Gear 1.2.1');
  await page.evaluate(() => scrollTo(0, 0));
  await expect(here).toBeHidden();
});

test('every fold on a tool page starts folded, and a link to a limit opens its fold', async ({ page }) => {
  await page.goto('dirt-gear/');
  expect(await page.locator('main details[open]').count()).toBe(0);
  await page.goto('pitbox/#lim-1');
  await expect(page.locator('#limits')).toHaveAttribute('open', '');
});

test('a link\'s icon comes before its fold, so Tab reaches it before what the fold holds', async ({ page }) => {
  await page.goto('pitbox/');
  const anc = page.locator('.fw > :first-child').first();
  await expect(anc).toHaveClass(/anc/);
});

test('the home page says how scores read beside the count, and points to the marks on How it works', async ({ page }) => {
  await page.goto('');
  await expect(page.locator('.cntr')).toContainText('A score sums up what was found and what could be checked');
  await expect(page.locator('.legend')).toHaveCount(0);
  await page.getByRole('link', { name: 'Reading a card' }).click();
  await expect(page).toHaveURL(/how\/#marks$/);
});

test('the footer has its two groups of links and the licence line', async ({ page }) => {
  await page.goto('');
  const f = page.locator('footer');
  for (const n of ['Request a tool', 'Suggest a question', 'Discuss the site', 'Source on GitHub', 'Data feed']) await expect(f.getByRole('link', { name: n })).toBeVisible();
  await expect(f).toContainText('Cards and data CC BY 4.0');
  // Side by side from 760px, who runs the site first (a renamed class once dropped them into one column).
  await page.setViewportSize({ width: 1280, height: 800 });
  const tops = await f.locator('.fabout, .flinks').evaluateAll((e) => e.map((x) => Math.round(x.getBoundingClientRect().top)));
  expect(tops).toHaveLength(3); expect(new Set(tops).size).toBe(1);
});

test('on a phone the five nav links fold behind the menu button; from 760px they stand on the one row of the header', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 700 });
  await page.goto('');
  const menu = page.getByRole('button', { name: 'Menu' }), links = page.locator('.nav a');
  await expect(links).toHaveCount(5);
  await expect(links.first()).toBeHidden();
  await menu.click();
  await expect(menu).toHaveAttribute('aria-expanded', 'true');
  for (const a of await links.all()) await expect(a).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(links.first()).toBeHidden();
  await expect(menu).toBeFocused();
  await page.setViewportSize({ width: 760, height: 700 });
  await expect(menu).toBeHidden();
  const tops = new Set(await links.evaluateAll((as) => as.map((a) => Math.round(a.getBoundingClientRect().top))));
  expect(tops.size).toBe(1);
});

test('without the script the nav links show and the menu button does not', async ({ browser }) => {
  const ctx = await browser.newContext({ javaScriptEnabled: false, viewport: { width: 390, height: 700 } });
  const page = await ctx.newPage();
  await page.goto('http://127.0.0.1:8790/');
  await expect(page.locator('.nav a').first()).toBeVisible();
  await expect(page.locator('.menu')).toBeHidden();
  await ctx.close();
});

test('Tools by feature: the name of a tool shows its features with the alternatives beside it, and the filters narrow them (the list, on a phone)', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('pitbox/');
  await page.getByRole('link', { name: 'Other tools with the same features' }).click();
  await expect(page).toHaveURL(/features\/\?q=Pitbox$/);
  await expect(page.locator('table.fg:visible')).toHaveCount(0);
  const map = page.locator('#track-map-and-radar');
  await expect(map).toBeVisible();
  await expect(map.locator('li.hit')).toHaveText(/Pitbox/);
  expect(await map.locator('li:visible').count()).toBeGreaterThan(1);
  await expect(page.locator('#adaptive-triggers')).toBeHidden();
  await page.locator('#fsource').selectOption('open');
  await expect(map.locator('li:visible').first()).toContainText('Open source');
  await expect(map.locator('li:visible').filter({ hasText: 'Closed source' })).toHaveCount(0);
  await expect(page).toHaveURL(/source=open/);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(390);
  await page.locator('#fq').fill('zzzz');
  await expect(page.locator('#fnone')).toBeVisible();
  await page.locator('#fclear').click();
  await expect(page.locator('#fcount')).toHaveText(/^\d+ features$/);
  await expect(page).toHaveURL(/features\/$/);
});

test('Tools by feature: on a desktop each group is a grid with the same tools as its list, and the search and the filters narrow it', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('features/');
  const grid = page.locator('#hud table.fg');
  await expect(grid).toBeVisible();
  await expect(page.locator('.feat:visible')).toHaveCount(0);
  const wrong = () => page.evaluate(() => [...document.querySelectorAll('table.fg thead th.c')].filter((h) => h.getClientRects().length)
    .filter((h) => [...h.closest('table').querySelectorAll(`td[data-f="${h.dataset.f}"] .yes`)].filter((y) => y.getClientRects().length).length !== document.getElementById(h.dataset.f).querySelectorAll('li:not([hidden])').length)
    .map((h) => h.textContent));
  expect(await wrong()).toEqual([]);
  const rows = await grid.locator('tbody tr:visible').count();
  await page.locator('#fgame').selectOption('GP Bikes');
  expect(await wrong()).toEqual([]);
  await page.locator('#fsource').selectOption('open');
  expect(await wrong()).toEqual([]);
  expect(await grid.locator('tbody tr:visible').count()).toBeLessThan(rows);
  await page.locator('#fclear').click();
  await page.locator('#fq').fill('pit board');
  await expect(grid.locator('thead th.c:visible')).toHaveText(['Pit board']);
  await expect(grid.locator('thead th.c:visible')).toHaveAttribute('title', await page.locator('#pit-board p').textContent());
});

test('Tools by feature: a group says how many tools it has, each counted once, and how many are left', async ({ page }) => {
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('features/');
  const note = page.locator('#hud .sumr .muted');
  const tools = (sel) => page.locator(`#hud ${sel}`).evaluateAll((all) => new Set(all.map((li) => li.dataset.tool)).size);
  const all = await tools('.feat li'), features = await page.locator('#hud .feat').count();
  await expect(note).toHaveText(`${all} tools · ${features} features`);
  await page.locator('#fq').fill('pit board');
  const left = await tools('.feat:not([hidden]) li:not([hidden])');
  expect(left).toBeLessThan(all);
  await expect(note).toHaveText(`${left} of ${all} tools · 1 of ${features} features`);
  await page.locator('#fclear').click();
  await page.locator('#ftool').selectOption('pitbox');  // one tool alone: only its features are counted
  await expect(note).toHaveText(/^\d+ features?$/);
});

test('Tools by feature: a link to a feature opens its group', async ({ page, isMobile }) => {
  await page.goto('features/#rumble');
  const group = page.locator('details:has(> * #rumble), details:has(> #rumble)').first();
  await expect(isMobile ? page.locator('#rumble') : group).toBeInViewport();
});

test("The tools list: a row's Features opens that tool's features alone", async ({ page }) => {
  await page.goto('./');
  const row = page.locator('#tools-grid > .card', { has: page.getByRole('link', { name: /^Features of / }) }).first();  // a tool may offer none
  const name = await row.locator('h3').textContent();
  await row.getByRole('link', { name: `Features of ${name}` }).click();
  await expect(page).toHaveURL(/features\/\?tool=[a-z0-9-]+$/);
  await expect(page.locator('#fcount')).toHaveText(new RegExp(`^${name}: \\d+ features?$`));
});

test("Tools by feature: a tool's page opens its features alone, and picking all tools brings the others back", async ({ page }) => {
  await page.goto('features/');
  const listed = await page.locator('.feat').evaluateAll((all) => all.filter((f) => f.querySelector('li[data-tool="pitbox"]')).map((f) => f.id));
  await page.goto('pitbox/');
  await page.getByRole('link', { name: 'Features ›', exact: true }).click();
  await expect(page).toHaveURL(/features\/\?tool=pitbox$/);
  expect(await page.locator('.feat:visible').evaluateAll((all) => all.map((f) => f.id))).toEqual(listed);
  await expect(page.locator('.ftool:visible, table.fg:visible')).toHaveCount(0);
  await expect(page.locator('#fcount')).toHaveText(`Pitbox: ${listed.length} features`);
  await expect(page.locator('#fgame')).toBeHidden();
  await expect(page.getByRole('link', { name: 'The facts about Pitbox' })).toHaveAttribute('href', /pitbox\/$/);
  await page.locator('#ftool').selectOption('');
  await expect(page).toHaveURL(/features\/$/);
  await expect(page.locator('#fgame')).toBeVisible();
  await expect(page.locator('.ftool:visible').nth(1)).toBeVisible();
});

// The 404 page as GitHub Pages serves it: under /mxb-facts/, for any address the site doesn't have, with a 404 status.
async function pages(page) {
  const fs = await import('node:fs'), path = await import('node:path');
  const site = path.resolve(import.meta.dirname, '../../../_site');
  await page.route('http://pages.test/mxb-facts/**', (r) => {
    let p = decodeURIComponent(new URL(r.request().url()).pathname.slice('/mxb-facts/'.length));
    if (p === '' || p.endsWith('/')) p += 'index.html';
    const f = path.join(site, p);
    if (fs.existsSync(f) && fs.statSync(f).isFile()) return r.fulfill({ path: f });
    return r.fulfill({ status: 404, path: path.join(site, '404.html'), contentType: 'text/html' });
  });
}

test('a release with no card gets a page that names it and links the newest card', async ({ page }) => {
  await pages(page);
  const res = await page.goto('http://pages.test/mxb-facts/dirt-gear/9.9/');
  expect(res.status()).toBe(404);
  await expect(page.locator('h1')).toHaveText('Dirt Gear 9.9 has no card yet');
  await page.getByRole('link', { name: 'Open Dirt Gear 1.2.1' }).click();
  await expect(page).toHaveURL('http://pages.test/mxb-facts/dirt-gear/');
});

test('an unknown tool gets a page that offers the search and a request', async ({ page }) => {
  await pages(page);
  await page.goto('http://pages.test/mxb-facts/some-new-tool/');
  await expect(page.locator('h1')).toHaveText('No card for “some-new-tool” yet');
  await expect(page.getByRole('link', { name: 'Request a tool or a re-check' })).toBeVisible();
  await page.getByRole('link', { name: /^Search the tools/ }).click();
  await expect(page.locator('#q')).toHaveValue('some new tool');
});

test('the 404 page names only what it is sure of', async ({ page }) => {
  await pages(page);
  await page.goto('http://pages.test/mxb-facts/pitbox/v3.0.4/');
  await expect(page.locator('h1')).toHaveText('Pitbox 3.0.4 has a card');
  await expect(page.getByRole('link', { name: 'Open Pitbox 3.0.4' })).toHaveAttribute('href', '/mxb-facts/pitbox/3.0.4/');
  await page.goto('http://pages.test/mxb-facts/badge/pitbox/1.0-beta.svg');
  await expect(page.locator('h1')).toHaveText('Pitbox 1.0-beta has no card yet');
  for (const u of ['how/nope/', 'api/v1/cards/nope.json', 'dirt-gear/index.htm']) {
    await page.goto('http://pages.test/mxb-facts/' + u);
    await expect(page.locator('h1')).not.toContainText('has no card yet');
    await expect(page.locator('h1')).not.toContainText('No card for');
  }
});

test('on a phone a fold\'s note goes under its title, so the title keeps its width', async ({ page }) => {
  await page.setViewportSize({ width: 360, height: 700 });
  await page.goto('how/');
  for (const w of await page.locator('details.fold > summary .ft').evaluateAll((ts) => ts.map((t) => t.getBoundingClientRect().width))) expect(w).toBeGreaterThan(200);
});

test('search also finds a tool by what its cards say, after the tools its own line matches, each answer linked to its row', async ({ page }) => {
  await page.goto('');
  await page.fill('#q', 'telemetry');
  await expect(page.locator('#count')).toHaveText(/^\d+ of \d+ tools, \d+ by what their cards say$/);
  // The tools found by their own line come first, then the label, then the tools found in their cards, each with its answers.
  const order = await page.locator('#tools-grid > :not([hidden])').evaluateAll(els => els.map(e => e.id === 'found-in' ? 'label' : e.querySelector('.finds:not([hidden])') ? 'found' : 'line'));
  expect(order.indexOf('label')).toBeGreaterThan(0);
  expect(order.slice(0, order.indexOf('label'))).not.toContain('found');
  expect(order.slice(order.indexOf('label') + 1).every(x => x === 'found')).toBe(true);
  // Each answer's link goes to its row on the card, which is there.
  const link = page.locator('.finds a').first();
  const href = await link.getAttribute('href');
  expect(href).toMatch(/\/#q-[A-Z]+\d+$/);
  await link.click();
  await expect(page.locator('#' + href.split('#')[1])).toBeVisible();
});

test('a release that did something its newest card no longer does still finds the tool, labelled with that release', async ({ page }) => {
  await page.goto('?q=compatibility');
  const card = page.locator('.card[data-id="holeshot"]');
  await expect(card.locator('.finds')).toBeVisible();
  await expect(card.locator('.finds mark').first()).toHaveText(/compatibility/i);
  await expect(card.locator('.finds .where', { hasText: /earlier release 0\.24\.2/ })).toHaveCount(1);
});

test('by category the found tools follow each category\'s own, with no extra label; Clear takes the answers away', async ({ page }) => {
  await page.goto('');
  await page.fill('#q', 'telemetry');
  await expect(page.locator('.finds:visible').first()).toBeVisible();
  await page.locator('#cat').selectOption('grouped');
  await expect(page.locator('#found-in')).toBeHidden();
  await page.locator('#clear').click();
  await expect(page.locator('.finds:visible')).toHaveCount(0);
  await expect(page.locator('#found-in')).toBeHidden();
});

test('a short word is matched on the tools\' own line only, not in every answer', async ({ page }) => {
  await page.goto('');
  // "qu" is in no tool's own line, and in many answers ("request", "requires").
  await page.fill('#q', 'telemetry');
  await expect(page.locator('.finds:visible').first()).toBeVisible();
  await page.fill('#q', 'qu');
  await expect(page.locator('#count')).toHaveText(/^0 of \d+ tools$/);
  await expect(page.locator('.finds:visible')).toHaveCount(0);
});

test('while the cards\' answers load, the list doesn\'t say that no tool matches', async ({ page }) => {
  let release;
  const held = new Promise(r => { release = r; });
  await page.route('**/assets/find.json', async route => { await held; await route.continue(); });
  await page.goto('');
  await page.fill('#q', 'compatibility');
  await expect(page.locator('#count')).toHaveText(/looking in what the cards say$/);
  await expect(page.locator('#none')).toBeHidden();
  release();
  await expect(page.locator('#count')).toHaveText(/^[1-9]\d* of \d+ tools, [1-9]\d* by what (its card says|their cards say)$/);
});

test('the search file holds only what the feed publishes, for every tool in the list', async ({ request }) => {
  const find = await (await request.get('assets/find.json')).json();
  const index = await (await request.get('api/v1/index.json')).json();
  expect(Object.keys(find.tools).sort()).toEqual(index.tools.map(t => t.id).sort());
  for (const t of index.tools.slice(0, 5)) {
    for (const [i, r] of t.releases.entries()) {
      const card = await (await request.get('api/v1/cards/' + r.card + '.json')).json();
      const plain = new Set(card.answers.map(a => a.id + '\n' + a.text_plain));
      for (const [id, , text] of find.tools[t.id][i][2]) expect(plain.has(id + '\n' + text)).toBe(true);
    }
  }
});

test('when only the cards hold the words, the found tools need no label to part them', async ({ page }) => {
  await page.goto('?q=compatibility');
  await expect(page.locator('.card[data-id="holeshot"] .finds')).toBeVisible();
  await expect(page.locator('#found-in')).toBeHidden();
});
