import {createServer} from 'node:http';
import {createStore} from './store.js';
import {refresh} from './sync.js';
const store = await createStore();
const cloud = process.env.STORE === 'firestore';
const server = createServer(async (req, res) => {
  const origin = req.headers.origin;
  // Cloud Run IAM protects this entire service. Shoppers read Firestore directly.
  if (!cloud && origin === 'http://localhost:8766') res.setHeader('Access-Control-Allow-Origin', origin);
  res.setHeader('Content-Type', 'application/json');
  res.setHeader('Cache-Control', 'no-store');
  try {
    if (req.method === 'GET' && req.url === '/health') { res.end('{"ok":true}'); return; }
    if (!cloud && req.method === 'GET' && req.url === '/catalog') {
      const snapshot = await store.read(); res.statusCode = snapshot?.payload ? 200 : 503;
      res.end(JSON.stringify(snapshot?.payload ? snapshot : {error: 'not_published'})); return;
    }
    if (req.method === 'POST' && req.url === '/refresh') {
      // Local admin endpoint cannot be invoked by websites (including form posts).
      if (!cloud && (origin || req.headers['x-local-admin'] !== '1')) { res.statusCode = 403; res.end('{}'); return; }
      const report = await refresh(store); res.statusCode = report.busy ? 409 : 200; res.end(JSON.stringify(report)); return;
    }
    res.statusCode = 404; res.end('{}');
  } catch (e) { console.error('price_sync_failed', e.message); res.statusCode = 500; res.end('{"error":"sync_failed"}'); }
});
server.requestTimeout = 20 * 60000;
server.listen(Number(process.env.PORT ?? 8770), cloud ? '0.0.0.0' : '127.0.0.1');
// Explicit local opt-in. Cloud Scheduler owns production scheduling.
if (!cloud && Number(process.env.REFRESH_INTERVAL_HOURS) >= 1) {
  setInterval(() => refresh(store).then(r => console.log(JSON.stringify(r))).catch(e => console.error(e.message)), Number(process.env.REFRESH_INTERVAL_HOURS) * 3600000).unref();
}
