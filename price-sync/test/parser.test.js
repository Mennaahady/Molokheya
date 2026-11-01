import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {parseObservation, safeUrl} from '../src/parser.js';
import {refresh} from '../src/sync.js';
const row = {product: 'Heinz Tomato Ketchup 500g', product_url: 'https://www.carrefouregypt.com/mafegy/en/ketchup/p/123', pack_quantity: .5, pack_unit: 'kg', price_egp: 100};
const evidence = {title: row.product, text: `${row.product}\nEGP 110.50\nAdd to cart`, available: true};
test('visible price with matching identity and exact pack is accepted', () => {
  const observation = parseObservation(row, evidence, new Date('2026-10-31T12:00:00Z'));
  assert.equal(observation.price_egp, 110.5);
  assert.equal(observation.checked_at_utc, '2026-10-31T12:00:00.000Z');
});
test('failed stock, changed identity, changed units, ambiguous sale and price shocks retain old observations', () => {
  for (const changed of [{available: false}, {title: 'Different Product 500g'}, {title: 'Heinz Tomato Ketchup 1kg'}, {text: `${row.product}\nEGP 100\nEGP 80`}, {text: `${row.product}\nEGP 0`}, {text: `${row.product}\nEGP 999`}]) {
    assert.throws(() => parseObservation(row, {...evidence, ...changed}));
  }
  assert.throws(() => parseObservation({...row, pack_unit: 'l'}, evidence));
});
test('all six source URLs are allowlisted; redirects and affiliate URLs cannot become targets', () => {
  for (const host of ['www.carrefouregypt.com', 'spinneys-egypt.com', 'baladyfarms.co', 'gourmetegypt.com', 'zadnaeg.com']) assert.equal(safeUrl(`https://${host}/product`).hostname, host);
  safeUrl('https://www.talabat.com/egypt/restaurant/628315/menu?aid=7884');
  for (const url of ['http://baladyfarms.co/x','https://127.0.0.1/x','https://baladyfarms.co.evil.example/x','https://baladyfarms.co/x?affiliate=1','https://user:pass@baladyfarms.co/x','https://baladyfarms.co:9000/x']) assert.throws(() => safeUrl(url));
});
test('real captured Balady pigeon and rabbit prices preserve piece counts', async () => {
  const captures = JSON.parse(await readFile(new URL('../../docs/research/2026-10-31-brand-prices/completion_observations.json', import.meta.url)));
  for (const capture of captures.slice(0, 2)) {
    const observation = parseObservation(capture, {title: capture.product, text: capture.visible_evidence.text, available: true});
    assert.equal(observation.price_egp, capture.price_egp);
    assert.equal(observation.pack_unit, 'piece');
  }
});
test('overlapping collector is rejected before browser creation', async () => {
  const result = await refresh({acquire: async () => false}, {collectorFactory: () => { throw Error('must_not_launch'); }});
  assert.equal(result.busy, true);
});
test('source failure cannot rewrite price or successful check timestamp', async () => {
  const seed = JSON.parse(await readFile(new URL('../catalog.seed.json', import.meta.url)));
  const original = JSON.stringify(seed);
  let written, released = false;
  const store = {acquire: async () => true, read: async () => ({payload: original, cursor: 0, published_at: '2026-10-30T00:00:00Z'}), write: async s => { written = s; }, release: async () => { released = true; }};
  const result = await refresh(store, {limit: 1, collectorFactory: async () => ({collect: async () => { throw Error('blocked'); }, close: async () => {}})});
  assert.equal(result.accepted, 0); assert.equal(written.payload, original);
  assert.equal(written.published_at, '2026-10-30T00:00:00Z'); assert.equal(released, true);
  assert.equal(written.cursor, 1);
});

const liveFixtures = JSON.parse(await readFile(new URL('./fixtures/accepted-public-listings.json', import.meta.url)));
for (const fixture of liveFixtures) {
  test(`recorded visible listing: ${fixture.host}`, () => {
    const checked = parseObservation(fixture.row, fixture.evidence);
    assert(checked.price_egp > 0);
    assert.equal(checked.pack_quantity, fixture.row.pack_quantity);
    assert.equal(checked.pack_unit, fixture.row.pack_unit);
  });
}
test('selected quote denominator and changed brands are validated', () => {
  const produce = {...row, product: 'Yellow Apples', brand: 'Unbranded', price_egp: 50};
  assert.equal(parseObservation(produce, {title: 'Yellow Apples', text: 'Yellow Apples\n49.975 EGP\n/ 0.5 Kg', available: true, packText: '0.5 Kg'}).price_egp, 49.975);
  assert.throws(() => parseObservation(row, {...evidence, title: 'Other Tomato Ketchup 500g'}));
  assert.throws(() => parseObservation(produce, {title: 'Yellow Apples', text: 'Yellow Apples\n49.975 EGP', available: true, packText: '1 kg'}));
});
