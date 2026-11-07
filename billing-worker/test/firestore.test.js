import {test} from 'node:test';
import assert from 'node:assert/strict';
import {Firestore, FirestoreError, encodeValue, decodeFields, encodeFields} from '../src/firestore.js';

const json = (status, body) => new Response(JSON.stringify(body), {status});

test('the HTTP transport is called without a Firestore instance receiver', async () => {
  const fetchImpl = async function () {
    if (this !== undefined) throw new TypeError('Illegal invocation: function called with incorrect `this` reference.');
    return json(200, {fields:{ok:{booleanValue:true}}});
  };
  const db = new Firestore({projectId:'p',token:async()=>'fixture-token',fetchImpl});
  assert.deepEqual(await db.get('fixtures/receiver'), {ok:true});
});
function client(handler) {
  const calls = [];
  const fetchImpl = async (url, init) => {
    const call = {url: String(url), method: init.method, body: init.body ? JSON.parse(init.body) : undefined, auth: init.headers.authorization};
    calls.push(call);
    return handler(call, calls.length);
  };
  return {calls, db: new Firestore({projectId: 'p', token: async () => 'tok', fetchImpl, backoffMs: 0})};
}

test('values round-trip, including nested maps, arrays, dates and big integers', () => {
  const original = {s: 'x', n: 3, f: 1.5, b: true, z: null, big: 253402300799999, m: {inner: {a: 1}}, list: [1, 'a']};
  assert.deepEqual(decodeFields(encodeFields(original)), original);
  assert.deepEqual(encodeValue(new Date('2026-11-02T00:00:00Z')), {timestampValue: '2026-11-02T00:00:00.000Z'});
  assert.deepEqual(encodeFields({keep: 1, drop: undefined}), {keep: {integerValue: '1'}});
  assert.throws(() => encodeValue(NaN));
});

test('get decodes a document and returns undefined for a missing one', async () => {
  const {db, calls} = client(call => call.url.endsWith('/a/b')
    ? json(200, {fields: {tier: {stringValue: 'premium'}}}) : json(404, {error: {status: 'NOT_FOUND'}}));
  assert.deepEqual(await db.get('a/b'), {tier: 'premium'});
  assert.equal(await db.get('a/missing'), undefined);
  assert.equal(calls[0].auth, 'Bearer tok');
});

test('a transaction reads under its id and commits buffered writes once, last write per path winning', async () => {
  const {db, calls} = client(call => {
    if (call.url.endsWith(':beginTransaction')) return json(200, {transaction: 'T1'});
    if (call.url.endsWith(':batchGet')) return json(200, [{found: {name: 'x', fields: {n: {integerValue: '2'}}}}]);
    return json(200, {});
  });
  const result = await db.transaction(async tx => {
    const doc = await tx.get('c/d');
    tx.set('c/d', {n: doc.n + 1});
    tx.set('c/d', {n: doc.n + 2});
    tx.set('c/e', {ok: true});
    return doc.n;
  });
  assert.equal(result, 2);
  const get = calls.find(c => c.url.endsWith(':batchGet'));
  assert.equal(get.body.transaction, 'T1');
  assert.deepEqual(get.body.documents, ['projects/p/databases/(default)/documents/c/d']);
  const commit = calls.find(c => c.url.endsWith(':commit'));
  assert.equal(commit.body.transaction, 'T1');
  assert.equal(commit.body.writes.length, 2);
  assert.equal(commit.body.writes[0].update.fields.n.integerValue, '4');
});

test('a missing document reads as undefined inside a transaction', async () => {
  const {db} = client(call => call.url.endsWith(':beginTransaction') ? json(200, {transaction: 'T'})
    : call.url.endsWith(':batchGet') ? json(200, [{missing: 'x'}]) : json(200, {}));
  assert.equal(await db.transaction(tx => tx.get('c/none')), undefined);
});

test('contention re-runs the whole callback; other failures do not', async () => {
  let commits = 0;
  const {db} = client(call => {
    if (call.url.endsWith(':beginTransaction')) return json(200, {transaction: `T${commits}`});
    if (call.url.endsWith(':commit')) return ++commits < 3 ? json(409, {error: {status: 'ABORTED'}}) : json(200, {});
    return json(200, {});
  });
  let runs = 0;
  await db.transaction(async tx => { runs++; tx.set('c/d', {a: 1}); });
  assert.equal(runs, 3);

  const failing = client(call => call.url.endsWith(':beginTransaction') ? json(200, {transaction: 'T'})
    : call.url.endsWith(':commit') ? json(500, {error: {status: 'INTERNAL'}}) : json(200, {}));
  await assert.rejects(failing.db.transaction(async tx => tx.set('c/d', {a: 1})), e => e instanceof FirestoreError && e.status === 500);
});

test('an error thrown by the callback rolls back and writes nothing', async () => {
  const {db, calls} = client(call => call.url.endsWith(':beginTransaction') ? json(200, {transaction: 'T'}) : json(200, {}));
  await assert.rejects(db.transaction(async tx => { tx.set('c/d', {a: 1}); throw new Error('boom'); }), /boom/);
  assert.ok(calls.some(c => c.url.endsWith(':rollback')));
  assert.ok(!calls.some(c => c.url.endsWith(':commit')));
});

test('where and list return paths relative to the documents root', async () => {
  const name = id => `projects/p/databases/(default)/documents/billing_purchases/${id}`;
  const {db, calls} = client(call => call.url.includes(':runQuery')
    ? json(200, [{document: {name: name('k1'), fields: {uid: {stringValue: 'u'}}}}, {readTime: 'now'}])
    : json(200, {documents: [{name: name('k2'), fields: {}}]}));
  assert.deepEqual(await db.where('billing_purchases', 'uid', 'EQUAL', 'u'), [{path: 'billing_purchases/k1', data: {uid: 'u'}}]);
  assert.equal(calls[0].body.structuredQuery.where.fieldFilter.op, 'EQUAL');
  assert.deepEqual((await db.list('billing_purchases')).map(r => r.path), ['billing_purchases/k2']);
});

test('write batches deletes and sets, and masks patches', async () => {
  const {db, calls} = client(() => json(200, {}));
  await db.write({deletes: Array.from({length: 401}, (_, i) => `c/d${i}`), sets: [['c/s', {a: 1}]], patches: [['c/p', {refresh_after: 5}]]});
  assert.equal(calls.length, 2);
  assert.equal(calls[0].body.writes.length, 400);
  const patch = calls[0].body.writes.find(w => w.updateMask);
  assert.deepEqual(patch.updateMask.fieldPaths, ['refresh_after']);
  assert.deepEqual(patch.currentDocument, {exists: true});
});
