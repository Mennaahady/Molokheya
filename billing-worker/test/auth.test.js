import {test} from 'node:test';
import assert from 'node:assert/strict';
import {SignJWT, generateKeyPair, createLocalJWKSet, exportJWK} from 'jose';
import {verifyFirebaseToken} from '../src/auth.js';

const {publicKey, privateKey} = await generateKeyPair('RS256');
const jwk = {...await exportJWK(publicKey), alg: 'RS256', use: 'sig'};
const keys = createLocalJWKSet({keys: [jwk]});
const sign = (claims = {}, {issuer = 'https://securetoken.google.com/proj', audience = 'proj', expires = '1h', key = privateKey} = {}) =>
  new SignJWT({firebase: {sign_in_provider: 'google.com'}, ...claims}).setProtectedHeader({alg: 'RS256'})
    .setSubject('uid-1').setIssuer(issuer).setAudience(audience).setIssuedAt().setExpirationTime(expires).sign(key);

test('a valid token yields the uid, email and verification state', async () => {
  const claims = await verifyFirebaseToken(await sign({email: 'a@example.test', email_verified: true}), 'proj', keys);
  assert.deepEqual(claims, {uid: 'uid-1', email: 'a@example.test', email_verified: true, billingSandbox: false});
});

test('only an explicit true counts as a verified email or a sandbox tester', async () => {
  const claims = await verifyFirebaseToken(await sign({email: 'a@example.test', email_verified: 'true', billingSandbox: 'yes'}), 'proj', keys);
  assert.deepEqual([claims.email_verified, claims.billingSandbox], [false, false]);
  assert.equal((await verifyFirebaseToken(await sign({billingSandbox: true}), 'proj', keys)).billingSandbox, true);
});

test('wrong project, expired, foreign-signed and anonymous tokens are all refused', async () => {
  await assert.rejects(verifyFirebaseToken(await sign({}, {issuer: 'https://securetoken.google.com/other'}), 'proj', keys));
  await assert.rejects(verifyFirebaseToken(await sign({}, {audience: 'other'}), 'proj', keys));
  await assert.rejects(verifyFirebaseToken(await sign({}, {expires: '-1m'}), 'proj', keys));
  const stranger = await generateKeyPair('RS256');
  await assert.rejects(verifyFirebaseToken(await sign({}, {key: stranger.privateKey}), 'proj', keys));
  await assert.rejects(verifyFirebaseToken(await sign({firebase: {sign_in_provider: 'anonymous'}}), 'proj', keys));
  await assert.rejects(verifyFirebaseToken(await sign({firebase: {}}), 'proj', keys));
});
