import {readFile, writeFile, mkdir, rename} from 'node:fs/promises';
import {randomUUID} from 'node:crypto';
import {resolve} from 'node:path';

export async function createStore() {
  if (process.env.STORE === 'firestore') {
    const {initializeApp, applicationDefault} = await import('firebase-admin/app');
    const {getFirestore, FieldValue} = await import('firebase-admin/firestore');
    initializeApp({credential: applicationDefault()});
    const db = getFirestore(), current = db.doc('price_catalogs/current'), lease = db.doc('price_sync_private/lease');
    const owner = randomUUID();
    return {
      read: async () => (await current.get()).data() ?? null,
      acquire: () => db.runTransaction(async tx => {
        const previous = (await tx.get(lease)).data();
        if (previous?.expires > Date.now()) return false;
        tx.set(lease, {owner, expires: Date.now() + 25 * 60000}); return true;
      }),
      release: () => db.runTransaction(async tx => { if ((await tx.get(lease)).data()?.owner === owner) tx.delete(lease); }),
      async write(snapshot, report) {
        if (Buffer.byteLength(snapshot.payload ?? '') > 900000) throw Error('catalog_too_large');
        const batch = db.batch();
        batch.set(current, snapshot);
        batch.set(db.doc('price_sync_private/latest_run'), {...report, recorded_at: FieldValue.serverTimestamp()});
        // Previous snapshot is kept for rollback; observations retain their own timestamps.
        const old = await this.read();
        if (old) batch.set(db.doc('price_sync_private/previous_catalog'), old);
        await batch.commit();
      }
    };
  }
  const dir = resolve(process.env.DATA_DIR ?? './data');
  await mkdir(dir, {recursive: true});
  let locked = false;
  const lockPath = resolve(dir, 'refresh.lock');
  const owner = randomUUID();
  return {
    read: async () => { try { return JSON.parse(await readFile(resolve(dir, 'catalog.json'), 'utf8')); } catch (e) { if (e.code === 'ENOENT') return null; throw e; } },
    acquire: async () => {
      if (locked) return false;
      const {open, unlink} = await import('node:fs/promises');
      try {
        const stale = JSON.parse(await readFile(lockPath, 'utf8'));
        if (stale.expires > Date.now()) return false;
        await unlink(lockPath);
      } catch (e) { if (e.code !== 'ENOENT') return false; }
      try {
        const handle = await open(lockPath, 'wx');
        await handle.writeFile(JSON.stringify({owner, expires: Date.now() + 25 * 60000}));
        await handle.close(); locked = true; return true;
      } catch (e) { if (e.code === 'EEXIST') return false; throw e; }
    },
    release: async () => {
      const {unlink} = await import('node:fs/promises');
      if (JSON.parse(await readFile(lockPath, 'utf8')).owner === owner) await unlink(lockPath);
      locked = false;
    },
    async write(snapshot, report) {
      const file = resolve(dir, 'catalog.json');
      try { await writeFile(resolve(dir, 'previous_catalog.json'), await readFile(file)); } catch (e) { if (e.code !== 'ENOENT') throw e; }
      await writeFile(`${file}.tmp`, JSON.stringify(snapshot)); await rename(`${file}.tmp`, file);
      await writeFile(resolve(dir, 'latest_run.json'), JSON.stringify(report, null, 2));
    }
  };
}
