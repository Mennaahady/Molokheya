import {SignJWT, importPKCS8, decodeJwt} from 'jose';
import {BillingError, PRODUCTS, BUNDLE_ID} from '../../billing-service/src/core.js';
import {ConfigError, parseServiceAccount, serviceAccountToken} from './google-auth.js';

const unavailable = () => new BillingError('store_verification_unavailable', 503);
const APPLE_HOSTS = {Production: 'api.storekit.itunes.apple.com', Sandbox: 'api.storekit-sandbox.itunes.apple.com'};

/**
 * Store proof for core.js, on Workers: Play through its REST API and Apple
 * through the App Store Server API, both with plain fetch and jose.
 *
 * Apple's answers carry JWS-signed transactions. They arrive over TLS from
 * Apple's own host in reply to our authenticated request, so they are decoded
 * without re-checking the x5c chain. What a client or a notification sends us
 * is only ever used to pick a transaction id to ask Apple about, never as
 * proof, so a forged payload can at worst trigger a lookup.
 */
export class StoreVerifier {
  constructor({env, fetchImpl = fetch, now = () => new Date()}) {
    this.env = env; this.now = now;
    // Keep the native Worker transport separate from the verifier's receiver.
    this.fetch = (...args) => fetchImpl(...args);
  }

  async #googleToken() {
    try {
      return await serviceAccountToken({account: parseServiceAccount(this.env.GOOGLE_SERVICE_ACCOUNT),
        now: this.now(), fetchImpl: this.fetch});
    } catch (error) {
      if (error instanceof ConfigError) throw unavailable();
      throw error;
    }
  }

  async googleRequest(path, {method = 'GET', body} = {}) {
    const response = await this.fetch(
      `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${BUNDLE_ID}/${path}`, {
        method, headers: {authorization: `Bearer ${await this.#googleToken()}`, 'content-type': 'application/json'},
        ...(body ? {body: JSON.stringify(body)} : {}), signal: AbortSignal.timeout(15000),
      });
    if (!response.ok) {
      throw response.status === 404 || response.status === 410 ? new BillingError('purchase_not_found', 400) : unavailable();
    }
    const text = await response.text();
    return text ? JSON.parse(text) : {};
  }

  async verify(request, context) {
    return request.platform === 'google_play' ? this.verifyGoogle(request) : this.verifyApple(request, context);
  }

  async verifyGoogle(request) {
    const token = encodeURIComponent(request.proof);
    const body = await this.googleRequest(`purchases/subscriptionsv2/tokens/${token}`);
    const lines = (body.lineItems ?? []).filter(item => PRODUCTS.has(item.productId));
    lines.sort((a, b) => Date.parse(b.expiryTime) - Date.parse(a.expiryTime));
    const line = lines[0];
    if (!line || !Number.isFinite(Date.parse(line.expiryTime))) throw new BillingError('invalid_store_expiry');
    const state = body.subscriptionState;
    return {platform: 'google_play', bundleId: BUNDLE_ID, productId: line.productId,
      originalId: request.proof, linkedOriginalId: body.linkedPurchaseToken ?? null,
      accountToken: body.externalAccountIdentifiers?.obfuscatedExternalAccountId,
      expiresAt: line.expiryTime,
      willRenew: state !== 'SUBSCRIPTION_STATE_CANCELED' && line.autoRenewingPlan?.autoRenewEnabled === true,
      active: ['SUBSCRIPTION_STATE_ACTIVE', 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD', 'SUBSCRIPTION_STATE_CANCELED'].includes(state),
      revoked: state === 'SUBSCRIPTION_STATE_EXPIRED', environment: body.testPurchase ? 'Sandbox' : 'Production',
      needsAcknowledgement: body.acknowledgementState !== 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED'};
  }

  async #appleJwt() {
    const {APPLE_IAP_PRIVATE_KEY: pem, APPLE_IAP_KEY_ID: keyId, APPLE_IAP_ISSUER_ID: issuer} = this.env;
    if (!pem || !keyId || !issuer) throw unavailable();
    try {
      const key = await importPKCS8(pem.trim().replace(/\\n/g, '\n'), 'ES256');
      return await new SignJWT({bid: BUNDLE_ID}).setProtectedHeader({alg: 'ES256', kid: keyId, typ: 'JWT'})
        .setIssuer(issuer).setAudience('appstoreconnect-v1')
        .setIssuedAt(Math.floor(this.now().getTime() / 1000)).setExpirationTime('10m').sign(key);
    } catch { throw unavailable(); }
  }

  /** `null` means Apple does not know the transaction in that environment. */
  async appleGet(environment, path, jwt) {
    const response = await this.fetch(`https://${APPLE_HOSTS[environment]}${path}`, {
      headers: {authorization: `Bearer ${jwt}`}, signal: AbortSignal.timeout(15000)});
    if (response.status === 404) return null;
    if (!response.ok) throw unavailable();
    return response.json();
  }

  async verifyApple(request, context) {
    let transactionId = request.transactionId;
    if (typeof request.proof === 'string' && request.proof.split('.').length === 3) {
      try { transactionId = String(decodeJwt(request.proof).transactionId ?? transactionId ?? ''); }
      catch { throw new BillingError('invalid_purchase'); }
    }
    if (!transactionId || !/^\d{1,128}$/.test(transactionId)) throw new BillingError('invalid_purchase');
    const jwt = await this.#appleJwt();
    for (const environment of ['Production', ...(context.allowSandbox ? ['Sandbox'] : [])]) {
      const first = await this.appleGet(environment, `/inApps/v1/transactions/${transactionId}`, jwt);
      if (!first?.signedTransactionInfo) continue;
      const firstTx = decodeJwt(first.signedTransactionInfo);
      const statuses = await this.appleGet(environment, `/inApps/v1/subscriptions/${transactionId}`, jwt);
      if (!statuses) continue;
      const candidates = [];
      for (const group of statuses.data ?? []) {
        for (const status of group.lastTransactions ?? []) {
          const tx = decodeJwt(status.signedTransactionInfo);
          if (tx.originalTransactionId !== firstTx.originalTransactionId) continue;
          const renewal = status.signedRenewalInfo ? decodeJwt(status.signedRenewalInfo) : {};
          candidates.push({tx, renewal, status: status.status});
        }
      }
      candidates.sort((a, b) => (b.tx.purchaseDate ?? 0) - (a.tx.purchaseDate ?? 0));
      const selected = candidates[0];
      if (!selected || selected.tx.type !== 'Auto-Renewable Subscription') throw new BillingError('invalid_purchase');
      const {tx, renewal, status} = selected;
      const expiry = status === 4 ? Math.max(tx.expiresDate ?? 0, renewal.gracePeriodExpiresDate ?? 0) : tx.expiresDate;
      if (!Number.isFinite(expiry)) throw new BillingError('invalid_store_expiry');
      return {platform: 'app_store', bundleId: tx.bundleId, productId: tx.productId,
        originalId: tx.originalTransactionId, accountToken: tx.appAccountToken,
        expiresAt: new Date(expiry).toISOString(), willRenew: renewal.autoRenewStatus === 1,
        active: status === 1 || status === 4, revoked: status === 5 || tx.revocationDate != null,
        environment: tx.environment};
    }
    throw new BillingError('invalid_purchase');
  }

  async acknowledge(proof) {
    if (proof.platform !== 'google_play' || !proof.needsAcknowledgement) return;
    await this.googleRequest(
      `purchases/subscriptions/${encodeURIComponent(proof.productId)}/tokens/${encodeURIComponent(proof.originalId)}:acknowledge`,
      {method: 'POST', body: {}});
  }
}

/** The originalTransactionId a signed Apple notification is about, or null. Unverified on purpose; see above. */
export function appleNotificationTarget(signedPayload) {
  try {
    const data = decodeJwt(signedPayload).data;
    if (data?.bundleId !== BUNDLE_ID || typeof data.signedTransactionInfo !== 'string') return null;
    const id = decodeJwt(data.signedTransactionInfo).originalTransactionId;
    return typeof id === 'string' && /^\d{1,128}$/.test(id) ? id : null;
  } catch { return null; }
}
