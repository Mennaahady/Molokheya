import {createApp} from './app.js';
import {verifyFirebaseToken} from './auth.js';
import {Firestore} from './firestore.js';
import {parseServiceAccount, serviceAccountToken} from './google-auth.js';
import {StoreVerifier} from './stores.js';

// Built per request so a Worker deployed before its secrets are set still
// answers the method gate and CORS, and fails soft (503) only where a secret
// is actually needed.
function build(env) {
  const now = () => new Date();
  const store = new Firestore({
    projectId: env.FIREBASE_PROJECT_ID,
    token: () => serviceAccountToken({account: parseServiceAccount(env.GOOGLE_SERVICE_ACCOUNT), now: now()}),
  });
  return createApp({env, store, verifier: new StoreVerifier({env, now}),
    verifyToken: token => verifyFirebaseToken(token, env.FIREBASE_PROJECT_ID), now});
}

export default {
  fetch: (request, env) => build(env).handle(request),
  scheduled: (_event, env, ctx) => { ctx.waitUntil(build(env).sweep()); },
};
