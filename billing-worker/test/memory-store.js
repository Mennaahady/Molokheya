/** In-memory stand-in for Firestore with the same surface as src/firestore.js. */
export class MemoryStore {
  data = new Map();
  chain = Promise.resolve();

  async get(path) { return structuredClone(this.data.get(path)); }

  transaction(work) {
    const next = this.chain.then(async () => {
      const pending = new Map();
      const result = await work({get: path => this.get(path), set: (path, value) => pending.set(path, structuredClone(value))});
      for (const [path, value] of pending) this.data.set(path, value);
      return result;
    });
    this.chain = next.catch(() => {});
    return next;
  }

  async where(collection, field, op, value, limit = 500) {
    const rows = [...this.data].filter(([path, data]) => path.split('/').length === 2 && path.startsWith(`${collection}/`)
      && (op === 'EQUAL' ? data[field] === value : data[field] != null && data[field] <= value));
    return rows.slice(0, limit).map(([path, data]) => ({path, data: structuredClone(data)}));
  }

  async list(collectionPath) {
    const depth = collectionPath.split('/').length + 1;
    return [...this.data].filter(([path]) => path.startsWith(`${collectionPath}/`) && path.split('/').length === depth)
      .map(([path, data]) => ({path, data: structuredClone(data)}));
  }

  async write({sets = [], deletes = [], patches = []}) {
    for (const [path, data] of sets) this.data.set(path, structuredClone(data));
    for (const [path, data] of patches) {
      if (!this.data.has(path)) throw new Error('missing document');
      this.data.set(path, {...this.data.get(path), ...structuredClone(data)});
    }
    for (const path of deletes) this.data.delete(path);
  }
}
