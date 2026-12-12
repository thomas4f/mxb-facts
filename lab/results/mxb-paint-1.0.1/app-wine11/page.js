// Loads MXB Paint's page from its own server (http://127.0.0.1:47821/) in Chromium (Linux, headless; not Edge on
// Windows), logs every request the page makes and what it shows, opens "Open from MX Bikes", takes a screenshot.
// usage: node page.js <run folder>
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const R = process.argv[2], log = [], reqs = [];
  const b = await chromium.launch({ headless: true });
  const page = await b.newPage({ viewport: { width: 1440, height: 900 } });
  page.on('request', r => reqs.push(r.method() + ' ' + r.url()));
  page.on('console', m => log.push('console: ' + m.text()));
  await page.goto('http://127.0.0.1:47821/', { waitUntil: 'load', timeout: 30000 }).catch(e => log.push('goto: ' + e.message));
  await page.waitForTimeout(5000);
  log.push('title: ' + await page.title());
  const open = await page.$('#mxbOpen');
  if (open && await open.isVisible()) { await open.click(); await page.waitForTimeout(3000); log.push('after Open from MX Bikes: ' + (await page.innerText('body')).replace(/\s+/g, ' ').slice(0, 600)); }
  await page.screenshot({ path: path.join(R, 'shot.png') });
  await b.close();
  fs.writeFileSync(path.join(R, 'page-log.txt'), log.join('\n') + '\n');
  fs.writeFileSync(path.join(R, 'requests.txt'), reqs.join('\n') + '\n');
})().catch(e => { fs.writeFileSync(path.join(process.argv[2], 'page-log.txt'), 'error: ' + e.stack + '\n'); process.exit(1); });
