import {chromium} from 'playwright';
import {safeUrl} from './parser.js';

export async function createCollector() {
  const browser = await chromium.launch({headless: true});
  return {
    close: () => browser.close(),
    async collect(row) {
      const target = safeUrl(row.product_url);
      // Fresh isolated context, no shopper login, cookies, address or browser profile.
      const context = await browser.newContext({locale: 'en-GB'});
      const page = await context.newPage();
      page.setDefaultTimeout(15000);
      await page.route('**/*', async route => {
        const request = route.request();
        if (['image', 'media', 'font'].includes(request.resourceType())) return route.abort();
        if (request.isNavigationRequest() && request.frame() === page.mainFrame()) {
          try { safeUrl(request.url()); } catch { return route.abort(); }
        }
        return route.continue();
      });
      try {
        const response = await page.goto(target.href, {waitUntil: 'domcontentloaded', timeout: 25000});
        if (!response?.ok()) throw Error(`http_${response?.status() ?? 'failed'}`);
        await page.waitForFunction(() => [...document.querySelectorAll('button')].some(b => !b.disabled && /add.*cart|increase quantity|increment|\badd\b/i.test(`${b.textContent} ${b.getAttribute('aria-label')}`)), null, {timeout: 15000});
        const evidence = await page.evaluate(({host, product}) => {
          const enabled = root => [...root.querySelectorAll('button')].some(b => !b.disabled && b.getAttribute('aria-disabled') !== 'true' && /add.*cart|increase quantity|increment|\badd\b/i.test(`${b.textContent} ${b.getAttribute('aria-label')}`));
          if (host === 'www.talabat.com') {
            const name = [...document.querySelectorAll('.item-name')].find(n => n.innerText.split('\n')[0].trim().toLowerCase() === product.toLowerCase());
            const card = name?.parentElement;
            return {title: name?.innerText.split('\n')[0] ?? '', text: card?.innerText ?? '', available: card ? enabled(card) : false};
          }
          const heading = document.querySelector('h1');
          let title = heading?.innerText.trim() ?? '';
          if (host === 'baladyfarms.co') title = document.title.split('|')[0].trim();
          // Walk up from the heading until the buy action belongs to the same subtree.
          let root = heading?.parentElement;
          while (root && root.tagName !== 'BODY' && !enabled(root)) root = root.parentElement;
          if (host === 'baladyfarms.co') root = document.querySelector('main') ?? document.body;
          if (!root || root.tagName === 'BODY') return {title, text: '', available: false};
          let text = root.innerText;
          text = text.split(/You may also like|Related products|Recently viewed|Customers also bought|Verified Customer Feedback/i)[0];
          let packText;
          if (host === 'spinneys-egypt.com') {
            // Scalable produce is sold by the visible price denominator.
            packText = text.match(/\/\s*(\d+(?:\.\d+)?)\s*(kg|gm|g|ml|l)\b/i)?.[0].slice(1);
          }
          if (host === 'zadnaeg.com') {
            const selected = root.querySelector('input[type=radio]:checked');
            packText = selected?.value?.replace(/كجم/g, 'kg').replace(/جرام/g, 'g');
          }
          return {title, text, packText, available: enabled(root)};
        }, {host: target.hostname, product: row.product});
        return evidence;
      } finally { await context.close(); }
    }
  };
}
