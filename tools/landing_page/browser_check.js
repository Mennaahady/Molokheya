#!/usr/bin/env node
/* Browser checks for the landing pages: layout, behaviour and screenshots.
 *
 *   NODE_PATH=$(npm root -g) node tools/landing_page/browser_check.js [layout|planner|app]
 *
 * Needs Playwright (npm i -g playwright once; Chromium comes with it). Serves landing/ on a local
 * port, blocks every outside request (fonts, analytics) so runs are fast and repeatable, loads the
 * English and Arabic pages, and exits non-zero if any check fails. Screenshots go to
 * tools/landing_page/out/ for a human look; the checks do not depend on how they look.
 */
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const LANDING = path.resolve(__dirname, '..', '..', 'landing');
const OUT = path.join(__dirname, 'out');
const TYPES = { '.html': 'text/html; charset=utf-8', '.css': 'text/css', '.js': 'text/javascript', '.json': 'application/json', '.jpg': 'image/jpeg', '.png': 'image/png', '.xml': 'application/xml', '.txt': 'text/plain' };
const PAGES = { en: '/', ar: '/ar/' };
const WIDTHS = [390, 768, 1280];

const results = [];
function check(name, ok, detail) {
  results.push({ name, ok: !!ok, detail });
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${ok || !detail ? '' : '  -> ' + detail}`);
}

function serve() {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      let p = decodeURIComponent(req.url.split('?')[0]);
      if (p.endsWith('/')) p += 'index.html';
      const file = path.join(LANDING, p);
      if (!file.startsWith(LANDING) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) { res.writeHead(404); return res.end(); }
      res.writeHead(200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream' });
      fs.createReadStream(file).pipe(res);
    });
    server.listen(0, '127.0.0.1', () => resolve(server));
  });
}

async function open(browser, base, lang, opts = {}) {
  const context = await browser.newContext({ viewport: { width: opts.width || 1280, height: opts.height || 900 }, reducedMotion: opts.reducedMotion || 'no-preference', javaScriptEnabled: opts.js !== false });
  await context.route('**/*', (route) => (route.request().url().startsWith(base) ? route.continue() : route.abort()));
  const page = await context.newPage();
  page.errors = [];
  page.on('pageerror', (e) => page.errors.push(String(e)));
  await page.goto(base + PAGES[lang], { waitUntil: 'load' });
  return { context, page };
}

const style = (page, selector, prop) => page.evaluate(([s, p]) => { const el = document.querySelector(s); return el ? getComputedStyle(el)[p] : null; }, [selector, prop]);

/* ---------------- layout ---------------- */
async function layout(browser, base) {
  fs.mkdirSync(OUT, { recursive: true });
  for (const lang of Object.keys(PAGES)) {
    for (const width of WIDTHS) {
      const { context, page } = await open(browser, base, lang, { width });
      const tag = `${lang} ${width}px`;
      const m = await page.evaluate(() => {
        const sign = document.querySelector('.signboard').getBoundingClientRect();
        const clipped = [...document.querySelectorAll('.tagp')].filter((t) => t.scrollWidth > t.clientWidth + 1).map((t) => t.textContent.trim());
        return { scrollWidth: document.documentElement.scrollWidth, inner: window.innerWidth, signLeft: sign.left, signRight: sign.right, clipped };
      });
      check(`${tag}: no horizontal scroll`, m.scrollWidth <= m.inner, `scrollWidth ${m.scrollWidth} > ${m.inner}`);
      check(`${tag}: sign inside viewport`, m.signLeft >= 0 && m.signRight <= m.inner, `sign ${m.signLeft}..${m.signRight}`);
      check(`${tag}: tags not clipped`, m.clipped.length === 0, m.clipped.join(' | '));
      const cut = await page.$$eval('#rows .row .nm span:first-child', (els) => els.filter((e) => e.scrollWidth > e.clientWidth + 1).map((e) => e.textContent.trim()));
      check(`${tag}: no dish name on the board is cut off`, cut.length === 0, cut.join(' | '));
      await page.screenshot({ path: path.join(OUT, `${lang}-${width}.png`), fullPage: true });
      await context.close();
    }
  }

  // One typeface: every element on both pages uses IBM Plex Sans Arabic.
  for (const lang of Object.keys(PAGES)) {
    const { context, page } = await open(browser, base, lang);
    const families = await page.evaluate(() => [...new Set([...document.querySelectorAll('body *')].map((e) => getComputedStyle(e).fontFamily.split(',')[0].replace(/["']/g, '').trim()))]);
    check(`${lang}: only IBM Plex Sans Arabic`, families.length === 1 && families[0] === 'IBM Plex Sans Arabic', families.join(' | '));
    await context.close();
  }

  // Sign sizes: Latin word up to 156px, Arabic word no bigger than 140px.
  {
    const en = await open(browser, base, 'en');
    const big = parseFloat(await style(en.page, '.big', 'fontSize'));
    check('en: Latin sign word is large (100 to 156px)', big >= 100 && big <= 156, `${big}px`);
    await en.context.close();
    const ar = await open(browser, base, 'ar');
    const bigAr = parseFloat(await style(ar.page, '.big', 'fontSize'));
    check('ar: Arabic sign word is at most 140px', bigAr >= 60 && bigAr <= 140, `${bigAr}px`);
    for (const sel of ['.eyebrow', '.hero h1', '.ticket .top', '.board-head span', '.tagp small:not(.ltr)']) {
      const ls = await style(ar.page, sel, 'letterSpacing');
      check(`ar: no letter-spacing on ${sel}`, ls === 'normal' || ls === '0px', ls);
    }
    check('ar: small Latin sign word keeps its tracking', (await style(ar.page, '.small.latin', 'letterSpacing')) !== 'normal');
    check('ar: ticker runs the right-to-left animation', (await style(ar.page, '.track', 'animationName')) === 'roll-rtl');
    await ar.context.close();
  }

  // Motion: on by default, off under reduced motion; content visible at rest either way.
  for (const lang of Object.keys(PAGES)) {
    const rm = await open(browser, base, lang, { reducedMotion: 'reduce' });
    check(`${lang}: reduced motion stops the ticker`, (await style(rm.page, '.track', 'animationName')) === 'none');
    check(`${lang}: reduced motion has no sticker animation`, (await style(rm.page, '.sticker', 'animationName')) === 'none');
    check(`${lang}: stickers visible at rest`, (await style(rm.page, '.sticker', 'opacity')) === '1');
    await rm.context.close();
    const on = await open(browser, base, lang);
    check(`${lang}: sticker animation runs by default`, (await style(on.page, '.sticker', 'animationName')) === 'slap');
    await on.context.close();
  }

  // No JavaScript: the first paint already holds the default card and board.
  for (const lang of Object.keys(PAGES)) {
    const { context, page } = await open(browser, base, lang, { js: false });
    const text = await page.evaluate(() => ({ kcal: document.getElementById('kcal').textContent, total: document.getElementById('total').textContent, rows: document.querySelectorAll('#rows .row').length }));
    check(`${lang}: no-JS shows 1,884 kcal and a 104 EGP board`, text.kcal === '1,884' && text.total === '104' && text.rows === 5, JSON.stringify(text));
    await context.close();
  }
}

/* ---------------- planner: profile, preferences, board ---------------- */
const SAY = {
  en: { lactose: 'Contains lactose', three: '3 dinners', days: ['Sat', 'Sun', 'Mon'], second: "Ta'meya" },
  ar: { lactose: 'فيه لاكتوز', three: '3 وجبات', days: ['السبت', 'الأحد', 'الاثنين'], second: 'طعمية' },
};
const LRI = '⁦', PDI = '⁩';

async function planner(browser, base) {
  for (const lang of Object.keys(PAGES)) {
    const say = SAY[lang];
    const { context, page } = await open(browser, base, lang);
    const text = (sel) => page.textContent(sel).then((t) => t.trim());
    const count = async (sel) => (await page.$$(sel)).length;
    const tile = (id) => `#tray .tile[data-id="${id}"]`;
    const blocked = (id) => page.getAttribute(tile(id), 'aria-disabled').then((v) => v === 'true');

    check(`${lang}: default card and board after load`, (await text('#kcal')) === '1,884' && (await text('#total')) === '104' && (await count('#tray .tile[aria-pressed="true"]')) === 5);

    // A blocked tile stays reachable by keyboard so its reason can be read, ignores clicks, and keeps readable colours.
    await page.click('.pchip[data-key="lactose"]');
    await page.focus(tile('om_ali'));
    check(`${lang}: a blocked tile can take keyboard focus`, await page.evaluate((s) => document.activeElement === document.querySelector(s), tile('om_ali')));
    const before = await text('#count');
    await page.dispatchEvent(tile('om_ali'), 'click');
    check(`${lang}: clicking a blocked tile changes nothing`, (await text('#count')) === before && (await blocked('om_ali')));
    const colours = await page.evaluate((s) => { const t = document.querySelector(s); return { bg: getComputedStyle(t).backgroundColor, why: getComputedStyle(t.querySelector('.why')).color }; }, tile('om_ali'));
    check(`${lang}: the reason sits on the cream tile in red`, colours.bg === 'rgb(255, 248, 238)' && colours.why === 'rgb(206, 17, 38)', JSON.stringify(colours));
    await page.click('.pchip[data-key="lactose"]');
    await page.reload();

    // Preferences rule dishes out; unticking does not bring them back; days renumber.
    await page.click('.pchip[data-key="lactose"]');
    const why = await text(`${tile('om_ali')} .why`);
    check(`${lang}: lactose rules out Om Ali with the reason`, (await blocked('om_ali')) && why === say.lactose, why);
    check(`${lang}: lactose also rules out Molokhia with Chicken`, await blocked('molokhia_chicken'));
    check(`${lang}: board drops to 3 dinners, 46`, (await text('#count')) === say.three && (await text('#total')) === '46', `${await text('#count')} / ${await text('#total')}`);
    await page.click('.pchip[data-key="lactose"]');
    check(`${lang}: unticking re-enables the tile but not the board`, !(await blocked('om_ali')) && (await text('#count')) === say.three);
    const days = await page.$$eval('#rows .row .day', (els) => els.map((e) => e.textContent.trim()));
    check(`${lang}: day labels run in order`, JSON.stringify(days) === JSON.stringify(say.days), days.join(','));
    await page.click(tile('ful_medames'));
    const names = await page.$$eval('#rows .row .nm span:first-child', (els) => els.map((e) => e.textContent.trim()));
    const days2 = await page.$$eval('#rows .row .day', (els) => els.map((e) => e.textContent.trim()));
    check(`${lang}: removing a middle dish renumbers the days`, names[1] === say.second && days2[1] === say.days[1] && names.length === 2, `${names.join(',')} / ${days2.join(',')}`);
    const src = await page.$eval('#rows .row img', (e) => e.getAttribute('src'));
    check(`${lang}: board rows use the 360 px art`, /assets\/anime\/[a-z_0-9]+-360\.jpg$/.test(src), src);

    // Diets.
    await page.click('.pchip[data-key="vegan"]');
    check(`${lang}: vegan rules out Fattah`, await blocked('fattah'));
    await page.click('.pchip[data-key="vegan"]');

    // Invalid profile values keep the last result and never print NaN.
    for (const bad of ['9', '17', '30.5', '', '121']) {
      await page.fill('#age', bad);
      const err = await text('#perr');
      const bodyText = await page.evaluate(() => document.body.innerText);
      check(`${lang}: age "${bad}" shows a message, keeps 1,884, no NaN`, err.length > 0 && (await text('#kcal')) === '1,884' && !/NaN|undefined/.test(bodyText), err);
    }
    await page.fill('#age', '30');
    check(`${lang}: a valid age clears the message`, (await text('#perr')) === '');

    // The fit line follows the profile.
    await page.fill('#weight', '80');
    check(`${lang}: heavier card gives 2,090 and a 627 dinner share`, (await text('#kcal')) === '2,090' && (await text('#fit')).includes('627'), `${await text('#kcal')} / ${await text('#fit')}`);
    await page.fill('#weight', '65');

    // Safety floor.
    await page.fill('#age', '40'); await page.fill('#height', '150'); await page.fill('#weight', '45');
    await page.selectOption('#activity', 'sedentary'); await page.click('label[for="gLose"]');
    check(`${lang}: floor raises a small profile to 1,200 and says so`, (await text('#kcal')) === '1,200' && (await page.isVisible('#floor')));
    if (lang === 'ar') {
      const adj = await text('#adj');
      check('ar: signed adjustment is isolated left-to-right', adj.startsWith(LRI) && adj.includes(PDI), JSON.stringify(adj));
    }
    await context.close();

    // Seven dinners at most.
    const cap = await open(browser, base, lang);
    for (const id of ['bamia_lahma', 'basbousa', 'fattah']) await cap.page.click(`#tray .tile[data-id="${id}"]`);
    check(`${lang}: the board stops at seven dinners`, (await cap.page.$$('#rows .row')).length === 7);
    await cap.context.close();

    // Planner data missing: the pre-rendered default stays, nothing throws.
    const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    await ctx.route('**/*', (r) => (!r.request().url().startsWith(base) || r.request().url().endsWith('planner-data.js') ? r.abort() : r.continue()));
    const p = await ctx.newPage();
    const errors = [];
    p.on('pageerror', (e) => errors.push(String(e)));
    await p.goto(base + PAGES[lang], { waitUntil: 'load' });
    check(`${lang}: without planner-data.js the default stays and nothing throws`, (await p.textContent('#kcal')).trim() === '1,884' && (await p.textContent('#total')).trim() === '104' && errors.length === 0, errors.join(' | '));
    await ctx.close();
  }
}

/* ---------------- app.js: analytics and the support link ---------------- */
async function app(browser, base) {
  for (const lang of Object.keys(PAGES)) {
    const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    await context.route('**/*', (route) => (route.request().url().startsWith(base) ? route.continue() : route.abort()));
    const page = await context.newPage();
    const errors = [], requested = [];
    page.on('pageerror', (e) => errors.push(String(e)));
    page.on('console', (m) => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) errors.push(m.text()); });
    page.on('request', (r) => requested.push(r.url()));
    // Links to the store and a mailto: would navigate away; stop that without stopping app.js hearing the click.
    await page.addInitScript(() => document.addEventListener('click', (e) => { if (e.target.closest('a[data-cta], #support-link')) e.preventDefault(); }, true));
    await page.goto(base + PAGES[lang], { waitUntil: 'load' });

    check(`${lang}: no request to the Firebase SDK`, !requested.some((u) => /firebasejs|gstatic\.com\/firebase/.test(u)), requested.filter((u) => /firebase/.test(u)).join(' '));
    check(`${lang}: no script or console errors`, errors.length === 0, errors.join(' | '));

    // Whichever tracked link the page has: a store badge once a listing is live, the "Open app" link before that.
    const placement = await page.evaluate(() => { const el = document.querySelector('[data-cta]'); return el ? el.getAttribute('data-cta') : null; });
    check(`${lang}: the page has a tracked app link`, placement !== null, 'no [data-cta] element');
    await page.click('[data-cta]');
    const events = await page.evaluate(() => Array.from(window.dataLayer || []).map((e) => Array.from(e)));
    check(`${lang}: app link click is tracked as open_app_click`, events.some((e) => e[0] === 'event' && e[1] === 'open_app_click' && e[2] && e[2].placement === placement), JSON.stringify(events.slice(-2)));

    await page.click('#support-link');
    await page.waitForFunction(() => document.getElementById('toast').textContent !== '', null, { timeout: 3000 }).catch(() => {});
    const toast = await page.evaluate(() => ({ cls: document.getElementById('toast').className, text: document.getElementById('toast').textContent }));
    check(`${lang}: support link shows the address in the toast`, /\bshow\b/.test(toast.cls) && toast.text.includes('support@molokheya-app.com'), JSON.stringify(toast));
    await context.close();
  }
}

const SUITES = { layout, planner, app };

(async () => {
  const wanted = process.argv.slice(2);
  const server = await serve();
  const base = `http://127.0.0.1:${server.address().port}`;
  const browser = await chromium.launch();
  try {
    for (const [name, fn] of Object.entries(SUITES)) if (!wanted.length || wanted.includes(name)) await fn(browser, base);
  } finally {
    await browser.close();
    server.close();
  }
  const failed = results.filter((r) => !r.ok);
  console.log(`\n${results.length - failed.length}/${results.length} checks passed`);
  process.exit(failed.length ? 1 : 0);
})();

module.exports = { SUITES, check, open, style, results };
