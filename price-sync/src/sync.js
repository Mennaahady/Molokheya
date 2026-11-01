import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {parseObservation, safeUrl} from './parser.js';
import {createCollector} from './browser.js';

export async function refresh(store, {limit = Infinity, collectorFactory = createCollector, budgetMs = 18 * 60000} = {}) {
  if (!await store.acquire()) return {busy: true};
  let collector;
  try {
    const seed = JSON.parse(await readFile(new URL('../catalog.seed.json', import.meta.url), 'utf8'));
    const previous = await store.read();
    const catalog = previous?.payload ? JSON.parse(previous.payload) : structuredClone(seed);
    // Only curated seed URLs are crawl targets, never URLs from request bodies.
    const targets = [...new Set(seed.products.map(p => safeUrl(p.product_url).href))];
    const start = previous?.cursor ?? 0;
    const report = {started_at: new Date().toISOString(), checked: 0, accepted: 0, changed: 0, rejected: [], total_targets: targets.length};
    collector = await collectorFactory();
    const deadline = Date.now() + budgetMs;
    let cursor = start;
    for (let step = 0; step < Math.min(targets.length, limit) && Date.now() < deadline; step++) {
      const url = targets[cursor % targets.length]; cursor++;
      const indexes = catalog.products.map((p, i) => p.product_url === url ? i : -1).filter(i => i >= 0);
      report.checked++;
      try {
        const evidence = await collector.collect(seed.products.find(p => p.product_url === url));
        const accepted = indexes.map(i => [i, parseObservation(catalog.products[i], evidence)]);
        for (const [i, row] of accepted) {
          if (row.price_egp !== catalog.products[i].price_egp) report.changed++;
          catalog.products[i] = row; report.accepted++;
        }
      } catch (error) { report.rejected.push({url, reason: error.message.slice(0, 140)}); }
    }
    report.finished_at = new Date().toISOString();
    // No successful checks means no new publication/freshness claim. Persist cursor
    // and diagnostics without replacing the last accepted catalog payload.
    const payload = report.accepted ? JSON.stringify(catalog) : previous?.payload;
    await store.write({payload: payload ?? null, revision: payload ? createHash('sha256').update(payload).digest('hex') : null, cursor: cursor % targets.length, published_at: report.accepted ? report.finished_at : previous?.published_at ?? null}, report);
    return report;
  } finally { try { await collector?.close(); } finally { await store.release(); } }
}
