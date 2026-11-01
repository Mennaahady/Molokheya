import {readFile} from 'node:fs/promises';
import {BillingError, PRODUCTS, BUNDLE_ID} from './core.js';

/** External store access is never attempted by the local demo harness. */
export class StoreVerifier {
  constructor({fetchImpl = fetch, authFactory = async () => { const {GoogleAuth} = await import('google-auth-library'); return new GoogleAuth({scopes:['https://www.googleapis.com/auth/androidpublisher']}); },
    local = () => process.env.FUNCTIONS_EMULATOR === 'true' || (process.env.GCLOUD_PROJECT ?? '').startsWith('demo-')} = {}) {
    this.fetch = fetchImpl; this.authFactory = authFactory; this.local = local;
  }
  checkExternalAccess() { if (this.local()) throw new BillingError('store_verification_unavailable',503); }
  async googleRequest(path, {method = 'GET', body} = {}) {
    this.checkExternalAccess();
    const client = await (await this.authFactory()).getClient();
    const {token} = await client.getAccessToken();
    if (!token) throw new BillingError('store_verification_unavailable',503);
    const response = await this.fetch(`https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${BUNDLE_ID}/${path}`, {
      method, headers:{authorization:`Bearer ${token}`, 'content-type':'application/json'},
      ...(body ? {body:JSON.stringify(body)} : {}), signal:AbortSignal.timeout(15000),
    });
    if (!response.ok) throw new BillingError(response.status === 404 ? 'purchase_not_found' : 'store_verification_unavailable', response.status === 404 ? 400 : 503);
    const text = await response.text();
    return text ? JSON.parse(text) : {};
  }
  async verify(request, context) {
    this.checkExternalAccess();
    return request.platform === 'google_play' ? this.verifyGoogle(request,context) : this.verifyApple(request,context);
  }
  async verifyGoogle(request, context) {
    const token = encodeURIComponent(request.proof);
    const body = await this.googleRequest(`purchases/subscriptionsv2/tokens/${token}`);
    const lines = (body.lineItems ?? []).filter(item=>PRODUCTS.has(item.productId));
    lines.sort((a,b)=>Date.parse(b.expiryTime)-Date.parse(a.expiryTime));
    const line = lines[0];
    if (!line || !Number.isFinite(Date.parse(line.expiryTime))) throw new BillingError('invalid_store_expiry');
    const state = body.subscriptionState;
    return {platform:'google_play', bundleId:BUNDLE_ID, productId:line.productId,
      originalId:request.proof, linkedOriginalId:body.linkedPurchaseToken ?? null,
      accountToken:body.externalAccountIdentifiers?.obfuscatedExternalAccountId,
      expiresAt:line.expiryTime, willRenew:state !== 'SUBSCRIPTION_STATE_CANCELED' && line.autoRenewingPlan?.autoRenewEnabled === true,
      active:['SUBSCRIPTION_STATE_ACTIVE','SUBSCRIPTION_STATE_IN_GRACE_PERIOD','SUBSCRIPTION_STATE_CANCELED'].includes(state),
      revoked:state === 'SUBSCRIPTION_STATE_EXPIRED', environment:body.testPurchase ? 'Sandbox' : 'Production',
      needsAcknowledgement:body.acknowledgementState !== 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED'};
  }
  async appleTools(environment) {
    this.checkExternalAccess();
    const {AppStoreServerAPIClient, SignedDataVerifier, Environment} = await import('@apple/app-store-server-library');
    const privateKey = process.env.APPLE_IAP_PRIVATE_KEY;
    const keyId = process.env.APPLE_IAP_KEY_ID;
    const issuerId = process.env.APPLE_IAP_ISSUER_ID;
    const appId = Number(process.env.APPLE_APP_ID);
    if (!privateKey || !keyId || !issuerId || !Number.isSafeInteger(appId) || appId <= 0) throw new BillingError('store_verification_unavailable',503);
    const roots = await Promise.all(['AppleRootCA-G3.cer','AppleRootCA-G2.cer'].map(file=>readFile(new URL(`../certs/${file}`,import.meta.url))));
    return {client:new AppStoreServerAPIClient(privateKey,keyId,issuerId,BUNDLE_ID,environment),
      verifier:new SignedDataVerifier(roots,true,environment,BUNDLE_ID,environment === Environment.PRODUCTION ? appId : undefined)};
  }
  async verifyApple(request, context) {
    const environments = ['Production', ...(context.allowSandbox ? ['Sandbox'] : [])];
    for (const environment of environments) {
      const {client,verifier} = await this.appleTools(environment);
      try {
        let transactionId = request.transactionId;
        if (request.proof.split('.').length === 3) {
          const signed = await verifier.verifyAndDecodeTransaction(request.proof);
          transactionId = signed.transactionId;
        }
        if (!transactionId || !/^\d{1,128}$/.test(transactionId)) throw new BillingError('invalid_purchase');
        const first = await client.getTransactionInfo(transactionId);
        const firstTx = await verifier.verifyAndDecodeTransaction(first.signedTransactionInfo);
        const statuses = await client.getAllSubscriptionStatuses(transactionId);
        const candidates = [];
        for (const group of statuses.data ?? []) {
          for (const status of group.lastTransactions ?? []) {
            const tx = await verifier.verifyAndDecodeTransaction(status.signedTransactionInfo);
            if (tx.originalTransactionId !== firstTx.originalTransactionId) continue;
            const renewal = status.signedRenewalInfo ? await verifier.verifyAndDecodeRenewalInfo(status.signedRenewalInfo) : {};
            candidates.push({tx,renewal,status:status.status});
          }
        }
        candidates.sort((a,b)=>(b.tx.purchaseDate ?? 0)-(a.tx.purchaseDate ?? 0));
        const selected = candidates[0];
        if (!selected || selected.tx.type !== 'Auto-Renewable Subscription') throw new BillingError('invalid_purchase');
        const {tx,renewal,status} = selected;
        const expiry = status === 4 ? Math.max(tx.expiresDate ?? 0,renewal.gracePeriodExpiresDate ?? 0) : tx.expiresDate;
        if (!Number.isFinite(expiry)) throw new BillingError('invalid_store_expiry');
        return {platform:'app_store', bundleId:tx.bundleId, productId:tx.productId,
          originalId:tx.originalTransactionId, accountToken:tx.appAccountToken,
          expiresAt:new Date(expiry).toISOString(), willRenew:renewal.autoRenewStatus === 1,
          active:status === 1 || status === 4, revoked:status === 5 || tx.revocationDate != null,
          environment:tx.environment};
      } catch (error) {
        if (error instanceof BillingError) throw error;
        // Sandbox is attempted only for a server-authorized sandbox tester.
        if (environment === environments.at(-1)) throw new BillingError('store_verification_unavailable',503);
      }
    }
    throw new BillingError('invalid_purchase');
  }
  async acknowledge(proof) {
    if (proof.platform !== 'google_play' || !proof.needsAcknowledgement) return;
    await this.googleRequest(`purchases/subscriptions/${encodeURIComponent(proof.productId)}/tokens/${encodeURIComponent(proof.originalId)}:acknowledge`,{method:'POST',body:{}});
  }
}
