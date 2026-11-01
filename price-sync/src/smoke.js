import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {createCollector} from './browser.js';
import {parseObservation} from './parser.js';
const seed = JSON.parse(await readFile(new URL('../catalog.seed.json', import.meta.url)));
const hosts = ['baladyfarms.co', 'gourmetegypt.com', 'zadnaeg.com', 'spinneys-egypt.com', 'www.carrefouregypt.com', 'www.talabat.com'];
const collector = await createCollector();
const results = [];
try {
  for (const host of hosts) {
    const row = seed.products.find(p => new URL(p.product_url).hostname === host);
    let evidence;
    try {
      evidence = await collector.collect(row);
      const checked = parseObservation(row, evidence);
      results.push({host, row, evidence, checked});
      console.log(host, 'accepted', checked.price_egp);
    } catch (e) {
      results.push({host, row, evidence, error: e.message});
      console.log(host, 'retained_previous', e.message.slice(0, 120));
    }
  }
} finally { await collector.close(); }
await mkdir('data', {recursive: true});
await writeFile('data/smoke.json', JSON.stringify(results, null, 2));
