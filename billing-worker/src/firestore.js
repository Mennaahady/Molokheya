/**
 * Firestore over REST, authorised as a service account, so security rules do
 * not apply. It exposes the same `get` / `transaction` shape the Admin SDK
 * wrapper in billing-service/src/index.js gives core.js, which is what lets
 * the billing logic run unchanged on a Worker.
 */

export class FirestoreError extends Error {
  constructor(status, code) { super(`firestore ${status} ${code ?? ''}`.trim()); this.name = 'FirestoreError'; this.status = status; this.code = code; }
  get aborted() { return this.status === 409 || this.code === 'ABORTED'; }
}

export function encodeValue(value) {
  if (value === null || value === undefined) return {nullValue: null};
  if (value instanceof Date) return {timestampValue: value.toISOString()};
  if (typeof value === 'string') return {stringValue: value};
  if (typeof value === 'boolean') return {booleanValue: value};
  if (typeof value === 'number') {
    if (!Number.isFinite(value)) throw new TypeError('Non-finite number');
    return Number.isInteger(value) ? {integerValue: String(value)} : {doubleValue: value};
  }
  if (Array.isArray(value)) return {arrayValue: {values: value.map(encodeValue)}};
  if (typeof value === 'object') return {mapValue: {fields: encodeFields(value)}};
  throw new TypeError(`Unsupported value type ${typeof value}`);
}

export function encodeFields(data) {
  const fields = {};
  for (const [key, value] of Object.entries(data)) if (value !== undefined) fields[key] = encodeValue(value);
  return fields;
}

/** Timestamps come back as their RFC 3339 string, which Date.parse reads. */
export function decodeValue(value) {
  if ('stringValue' in value) return value.stringValue;
  if ('integerValue' in value) return Number(value.integerValue);
  if ('doubleValue' in value) return value.doubleValue;
  if ('booleanValue' in value) return value.booleanValue;
  if ('timestampValue' in value) return value.timestampValue;
  if ('arrayValue' in value) return (value.arrayValue.values ?? []).map(decodeValue);
  if ('mapValue' in value) return decodeFields(value.mapValue.fields);
  if ('referenceValue' in value) return value.referenceValue;
  return null;
}

export function decodeFields(fields = {}) {
  return Object.fromEntries(Object.entries(fields).map(([key, value]) => [key, decodeValue(value)]));
}

const API = 'https://firestore.googleapis.com/v1';

export class Firestore {
  constructor({projectId, token, fetchImpl = fetch, attempts = 6, backoffMs = 40, apiBase = API}) {
    this.projectId = projectId; this.token = token; this.attempts = attempts;
    // Workers rejects native fetch when called with this database as receiver.
    this.fetch = (...args) => fetchImpl(...args);
    this.backoffMs = backoffMs; this.api = apiBase;
  }
  get root() { return `projects/${this.projectId}/databases/(default)/documents`; }
  name(path) { return `${this.root}/${path}`; }
  pathOf(name) { return name.slice(this.root.length + 1); }

  async #request(url, {method = 'POST', body} = {}) {
    const response = await this.fetch(url, {
      method,
      headers: {authorization: `Bearer ${await this.token()}`, 'content-type': 'application/json'},
      ...(body === undefined ? {} : {body: JSON.stringify(body)}),
    });
    if (response.status === 404 && method === 'GET') return null;
    if (!response.ok) {
      const failure = await response.json().catch(() => ({}));
      throw new FirestoreError(response.status, failure?.error?.status);
    }
    return response.json();
  }
  #post(suffix, body) { return this.#request(`${this.api}/${this.root}${suffix}`, {body}); }

  async get(path) {
    const encoded = path.split('/').map(encodeURIComponent).join('/');
    const doc = await this.#request(`${this.api}/${this.root}/${encoded}`, {method: 'GET'});
    return doc ? decodeFields(doc.fields) : undefined;
  }

  async #batchGet(path, transaction) {
    const rows = await this.#post(':batchGet', {documents: [this.name(path)], transaction});
    const found = rows.find(row => row.found)?.found;
    return found ? decodeFields(found.fields) : undefined;
  }

  /**
   * Read-write transaction. Reads see the state at begin; writes are buffered
   * and sent in one commit, last write to a path wins. A contention abort
   * re-runs the whole callback, so the callback must not have side effects.
   */
  async transaction(action) {
    for (let attempt = 1; ; attempt++) {
      const {transaction} = await this.#post(':beginTransaction', {options: {readWrite: {}}});
      const writes = new Map();
      const tx = {
        get: path => this.#batchGet(path, transaction),
        set: (path, data) => writes.set(path, {update: {name: this.name(path), fields: encodeFields(data)}}),
      };
      try {
        const result = await action(tx);
        await this.#post(':commit', {writes: [...writes.values()], transaction});
        return result;
      } catch (error) {
        // Contention can surface on a read or on the commit; either way the
        // server has ended the transaction. Anything else gets rolled back.
        const contended = error instanceof FirestoreError && error.aborted;
        if (!contended) await this.#post(':rollback', {transaction}).catch(() => {});
        if (!contended || attempt >= this.attempts) throw error;
        // Jitter, or the writers that just collided collide again in step.
        await new Promise(resolve => setTimeout(resolve, Math.random() * this.backoffMs * attempt));
      }
    }
  }

  /** Documents matching a structured query, as `{path, data}`. */
  async query(structuredQuery, parentPath = '') {
    const parent = parentPath ? `/${parentPath}` : '';
    const rows = await this.#request(`${this.api}/${this.root}${parent}:runQuery`, {body: {structuredQuery}});
    return rows.filter(row => row.document).map(row => ({path: this.pathOf(row.document.name), data: decodeFields(row.document.fields)}));
  }

  where(collectionId, field, op, value, limit = 500) {
    return this.query({from: [{collectionId}], limit,
      where: {fieldFilter: {field: {fieldPath: field}, op, value: encodeValue(value)}}});
  }

  /** Documents directly inside one collection, for erasing a known sub-tree. */
  async list(collectionPath, pageSize = 300) {
    const rows = await this.#request(`${this.api}/${this.root}/${collectionPath}?pageSize=${pageSize}`, {method: 'GET'});
    return (rows?.documents ?? []).map(doc => ({path: this.pathOf(doc.name), data: decodeFields(doc.fields)}));
  }

  /** Unconditional writes outside a transaction. `sets` replace, `deletes` remove. */
  async write({sets = [], deletes = [], patches = []}) {
    const writes = [
      ...sets.map(([path, data]) => ({update: {name: this.name(path), fields: encodeFields(data)}})),
      ...patches.map(([path, data]) => ({update: {name: this.name(path), fields: encodeFields(data)},
        updateMask: {fieldPaths: Object.keys(data)}, currentDocument: {exists: true}})),
      ...deletes.map(path => ({delete: this.name(path)})),
    ];
    for (let i = 0; i < writes.length; i += 400) await this.#post(':commit', {writes: writes.slice(i, i + 400)});
  }
}
