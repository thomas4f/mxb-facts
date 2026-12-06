// Drives the tuner page the way the launcher opens it (an app window with --allow-file-access-from-files and its own
// profile), in Chromium (Linux, headless; not Edge or Chrome on Windows), against a made-up Documents folder: picks the
// test bike, starts the engine, moves one slider, exports. Logs every request the page makes, every file it reads,
// what it shows, and the export's file list. usage: node run.js <run folder>
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const R = process.argv[2], log = [], reqs = [];
  const say = s => { log.push(s); };
  const ctx = await chromium.launchPersistentContext(path.join(R, 'profile'), {
    headless: true, acceptDownloads: true,
    args: ['--allow-file-access-from-files', '--no-first-run', '--no-default-browser-check', '--autoplay-policy=no-user-gesture-required'],
  });
  const page = ctx.pages()[0] || await ctx.newPage();
  page.on('request', r => reqs.push(r.url()));
  page.on('console', m => say('console: ' + m.text()));
  await page.goto('file://' + path.join(R, 'app', 'MXB_Exhaust_Tuner.html'));
  await page.waitForTimeout(3000);
  say('auto box: ' + (await page.textContent('#autoInfo')));
  await page.selectOption('#bikePick', { index: 1 });
  await page.waitForTimeout(3000);
  say('load message: ' + (await page.textContent('#loadMsg')));
  await page.click('#play'); await page.waitForTimeout(1500);
  await page.$eval('#s_bass', e => { e.value = 6; e.dispatchEvent(new Event('input')); });
  await page.fill('#tag', 'labtest');
  const dl = page.waitForEvent('download', { timeout: 60000 });
  await page.click('#export');
  const d = await dl; const to = path.join(R, 'export.zip'); await d.saveAs(to);
  say('export: ' + d.suggestedFilename());
  say('export message: ' + (await page.textContent('#expMsg')));
  await page.screenshot({ path: path.join(R, 'shot.png'), fullPage: false });
  await ctx.close();
  fs.writeFileSync(path.join(R, 'page-log.txt'), log.join('\n') + '\n');
  fs.writeFileSync(path.join(R, 'requests.txt'), reqs.join('\n') + '\n');
})().catch(e => { fs.writeFileSync(path.join(process.argv[2], 'page-log.txt'), 'error: ' + e.stack + '\n'); process.exit(1); });
