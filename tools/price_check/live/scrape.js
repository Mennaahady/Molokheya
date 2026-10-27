// Saves each shop page listed in shops.local.json to ../pages/<file>, fully loaded.
//
//   cd tools/price_check/live
//   npm install && npx playwright install chromium     (once)
//   node scrape.js                  # every shop
//   node scrape.js "shop a"         # only shops whose store/file/url contains "shop a"
//
// It opens a real, visible Chrome-style window from your own computer and your
// own connection, scrolls until nothing new loads, and saves the rendered HTML.
// If a site shows a "verify you are human" page, solve it in the window; the
// script waits for the product list. It does not try to hide that it is a
// browser, and it pauses between pages. Parsing happens later, offline, in
// ../refresh.py.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const OUT = path.join(__dirname, '..', 'pages');
const shops = require('./shops.local.json');
const filter = (process.argv[2] || '').toLowerCase();

// What counts as "a product on the page", per site, to know when scrolling has loaded everything.
const COUNT = {
  tiles: () => document.querySelectorAll('.product-title').length,
  links: () => document.querySelectorAll('a[href*="/p/"] span').length,
  cards: () => document.querySelectorAll('article.ProductCard').length,
  amazon: () => document.querySelectorAll('[data-component-type="s-search-result"]').length,
  noon: () => document.querySelectorAll('[data-qa="plp-product-box"]').length,
};

async function loadEverything(page, site) {
  const count = () => page.evaluate(COUNT[site]);
  // wait (up to 3 minutes) for the first products; this is where a human check can be solved by hand
  await page.waitForFunction(`(${COUNT[site]})() > 0`, null, { timeout: 180000 });
  let stable = 0, last = -1;
  while (stable < 4) {
    await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
    // "show more" style buttons, if the page has them
    const more = page.getByRole('button', { name: /show more|load more|view more/i });
    if (await more.count()) { await more.first().click({ timeout: 3000 }).catch(() => {}); }
    await page.waitForTimeout(1800);
    const n = await count();
    stable = n === last ? stable + 1 : 0;
    last = n;
  }
  return last;
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch({ headless: false });
  const context = await browser.newContext({ locale: 'en-US', viewport: { width: 1400, height: 900 } });
  for (const shop of shops) {
    if (filter && !`${shop.store} ${shop.file} ${shop.url}`.toLowerCase().includes(filter)) continue;
    const page = await context.newPage();
    try {
      console.log(`\n${shop.store}: ${shop.url}`);
      await page.goto(shop.url, { waitUntil: 'domcontentloaded', timeout: 60000 });
      const n = await loadEverything(page, shop.layout);
      fs.writeFileSync(path.join(OUT, shop.file), await page.content(), 'utf8');
      console.log(`  saved ${shop.file} (${n} product elements)`);
    } catch (e) {
      console.log(`  FAILED: ${e.message.split('\n')[0]}`);
    }
    await page.close();
    await new Promise((r) => setTimeout(r, 4000 + Math.random() * 3000));
  }
  await browser.close();
})();
