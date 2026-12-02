// The top of every kind of page, on a phone and a desktop, in the dark theme: a change in how the site looks shows up here.
import { test, expect } from '@playwright/test';
import { PAGES } from './pages.mjs';

for (const [name, url] of PAGES) {
  test(`${name} looks as before`, async ({ page }) => {
    await page.emulateMedia({ colorScheme: 'dark', reducedMotion: 'reduce' });
    await page.goto(url);
    await page.evaluate(() => document.fonts.ready);
    // What "Where it's published" says, and how many rows it has, comes from the daily inventory (registry/releases.json):
    // its height is fixed and its tiles masked, so the page around it is still compared; its statuses are pinned by
    // tests/test_build.py.
    await page.addStyleTag({ content: '.box.where { height: 160px; overflow: hidden }' });
    await expect(page).toHaveScreenshot(`${name}.png`, { mask: [page.locator('.where .src')] });
  });
}
