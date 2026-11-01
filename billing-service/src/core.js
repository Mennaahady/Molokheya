import {createHash, randomUUID} from 'node:crypto';

export const PRODUCTS = new Set(['molokheya_plus_monthly', 'molokheya_plus_yearly']);
export const BUNDLE_ID = 'com.molokheya.app';
export const hash = value => createHash('sha256').update(value).digest('hex');
export class BillingError extends Error {
  constructor(code, status = 400) { super(code); this.code = code; this.status = status; }
}
export function summarize(grants, now = new Date()) {
  const active = Object.values(grants ?? {}).filter(g => Number.isFinite(Date.parse(g.expires_at)) && Date.parse(g.expires_at) > now.getTime());
  active.sort((a,b) => Date.parse(b.expires_at) - Date.parse(a.expires_at));
  const selected = active[0];
  const renewing = active.find(g => g.will_renew === true && ['google_play','app_store'].includes(g.source));
  const billing = renewing ?? selected;
  return {tier: selected ? 'premium' : 'free', billing_period: billing?.billing_period ?? null,
    expires_at: selected?.expires_at ?? null, will_renew: renewing != null,
    source: billing?.source ?? 'none', product_id: billing?.product_id ?? null,
    last_verified_at: now.toISOString(), verification_version: 1};
}
export function validateProof(proof, context, now = new Date()) {
  if (!proof || !PRODUCTS.has(proof.productId) || proof.bundleId !== BUNDLE_ID ||
      !['google_play','app_store'].includes(proof.platform) ||
      typeof proof.originalId !== 'string' || !proof.originalId ||
      proof.accountToken !== context.accountToken) throw new BillingError('purchase_not_owned', 403);
  if (!['Production','Sandbox'].includes(proof.environment)) throw new BillingError('invalid_store_environment');
  if (proof.environment === 'Sandbox' && !context.allowSandbox) throw new BillingError('sandbox_not_allowed', 403);
  const expiry = Date.parse(proof.expiresAt);
  if (!Number.isFinite(expiry)) throw new BillingError('invalid_store_expiry');
  const active = proof.active === true && !proof.revoked && expiry > now.getTime();
  return {expires_at: active ? new Date(expiry).toISOString() : now.toISOString(),
    source: proof.platform, product_id: proof.productId,
    billing_period: proof.productId.endsWith('_yearly') ? 'yearly' : 'monthly',
    will_renew: active && proof.willRenew === true,
    receipt_key: hash(`${proof.platform}:${proof.originalId}`)};
}

/** The store adapter is server-owned. No client-provided expiry or tier is used. */
export class BillingService {
  constructor(store, verifier, {clock = () => new Date(), uuid = randomUUID} = {}) {
    this.store = store; this.verifier = verifier; this.clock = clock; this.uuid = uuid;
  }
  async context(uid, claims = {}) {
    return this.store.transaction(async tx => {
      const path = `billing_accounts/${uid}`;
      const [oldValue, erased, visible] = await Promise.all([
        tx.get(path), tx.get(`billing_erased/${hash(uid)}`),
        tx.get(`users/${uid}/verifiedSubscription/current`),
      ]);
      if (erased) throw new BillingError('account_deleted',401);
      const old = oldValue ?? {};
      const now = this.clock().getTime();
      const window = now - (old.rate_window ?? 0) < 60000;
      const count = window ? (old.rate_count ?? 0) + 1 : 1;
      if (count > 30) throw new BillingError('rate_limited', 429);
      const context = {...old, accountToken: old.accountToken ?? this.uuid(), allowSandbox: claims.billingSandbox === true,
        rate_window: window ? old.rate_window : now, rate_count: count, grants: old.grants ?? {}};
      tx.set(path, context);
      // Restore a deleted visible grant from private server truth without
      // extending it or consuming another trial/promo claim.
      if (!visible && Object.keys(context.grants).length > 0) {
        tx.set(`users/${uid}/verifiedSubscription/current`, summarize(context.grants,this.clock()));
      }
      return context;
    });
  }
  async verify(uid, request, claims = {}) {
    if (!['google_play','app_store'].includes(request.platform) || !PRODUCTS.has(request.productId) ||
        typeof request.proof !== 'string' || !request.proof || request.proof.length > 16000 ||
        (request.transactionId != null && !/^\d{1,128}$/.test(request.transactionId))) throw new BillingError('invalid_purchase');
    const context = await this.context(uid, claims);
    const observedAt = this.clock().toISOString();
    const proof = {...await this.verifier.verify(request, context), observedAt};
    if (proof.platform !== request.platform) throw new BillingError('invalid_purchase');
    return {entitlement:await this.applyProof(uid,proof,request,context), activePurchase:proof.active === true && !proof.revoked && Date.parse(proof.expiresAt) > this.clock().getTime()};
  }
  async applyProof(uid, proof, request, context) {
    const now = this.clock();
    const key = hash(`${proof.platform}:${proof.originalId}`);
    const result = await this.store.transaction(async tx => {
      const path = `billing_accounts/${uid}`;
      const linked = proof.linkedOriginalId ? hash(`${proof.platform}:${proof.linkedOriginalId}`) : null;
      const [account, owner, linkedOwner, legacy, erased] = await Promise.all([
        tx.get(path), tx.get(`billing_purchases/${key}`),
        linked ? tx.get(`billing_purchases/${linked}`) : null,
        proof.accountToken == null ? tx.get(`billing_migrations/${key}`) : null,
        tx.get(`billing_erased/${hash(uid)}`),
      ]);
      if (erased) throw new BillingError('account_deleted',401);
      // Old receipts without an account token require an explicit Admin-only
      // ownership approval. A conflicting store binding is never overridden.
      const ownedProof = proof.accountToken == null && legacy?.approved === true && legacy.uid === uid
        ? {...proof,accountToken:context.accountToken} : proof;
      const grant = {...validateProof(ownedProof, context, now), observed_at:proof.observedAt ?? now.toISOString()};
      if (!account || account.accountToken !== ownedProof.accountToken) throw new BillingError('purchase_not_owned', 403);
      if ((owner && owner.uid !== uid) || (linkedOwner && linkedOwner.uid !== uid)) throw new BillingError('purchase_already_claimed', 409);
      const grants = {...account.grants};
      const current = grants[proof.platform];
      // An old/refunded Play token must not erase a newer replacement purchase.
      const newerObservation = current?.receipt_key === key && Date.parse(current.observed_at ?? "") > Date.parse(grant.observed_at);
      const replaces = !owner?.superseded_by && !newerObservation && (!current || current.receipt_key === key || current.receipt_key === linked ||
        Date.parse(grant.expires_at) > Date.parse(current.expires_at));
      if (replaces) grants[proof.platform] = grant;
      if (linked && linked !== key) tx.set(`billing_purchases/${linked}`, {...linkedOwner, uid, superseded_by:key, refresh_after:253402300799999});
      const entitlement = summarize(grants, now);
      tx.set(path, {...account, grants});
      tx.set(`billing_purchases/${key}`, {...owner, uid, platform: proof.platform, original_id: proof.originalId,
        proof: request.proof, transaction_id: request.transactionId ?? null, product_id: proof.productId,
        refresh_after: owner?.superseded_by ? 253402300799999 : Date.parse(proof.expiresAt) < now.getTime() - 30 * 86400000 ? 253402300799999 : now.getTime() + 6 * 3600000});
      tx.set(`users/${uid}/verifiedSubscription/current`, entitlement);
      return entitlement;
    });
    // Successful delivery is persisted before acknowledgement. A retry is safe.
    if (proof.active && !proof.revoked && Date.parse(proof.expiresAt) > now.getTime()) await this.verifier.acknowledge?.(proof);
    return result;
  }
  async grant(uid, kind, {code, email, emailVerified = false} = {}, claims = {}) {
    if (!['trial','promo','waitlist'].includes(kind)) throw new BillingError('invalid_grant');
    if (kind === 'promo' && (typeof code !== 'string' || !/^[A-Za-z0-9_-]{1,64}$/.test(code.trim()))) return {result:'notFound'};
    const context = await this.context(uid, claims);
    const now = this.clock();
    const normalizedCode = code?.trim();
    const grantKey = kind === 'promo' ? `promo_${hash(normalizedCode)}` : kind;
    return this.store.transaction(async tx => {
      const accountPath = `billing_accounts/${uid}`;
      const ledgerPath = `billing_grants/${uid}/claims/${grantKey}`;
      const [account, previous, oldTrial, promo, waitlist, oldPromo, erased] = await Promise.all([
        tx.get(accountPath), tx.get(ledgerPath),
        kind === 'trial' ? tx.get(`users/${uid}/freeTrial/current`) : Promise.resolve(null),
        kind === 'promo' ? tx.get(`promoCodes/${normalizedCode}`) : Promise.resolve(null),
        kind === 'waitlist' && emailVerified && email ? tx.get(`waitlist/${email.trim().toLowerCase()}`) : Promise.resolve(null),
        kind === 'promo' ? tx.get(`users/${uid}/redeemedPromoCodes/${normalizedCode}`) : Promise.resolve(null),
        tx.get(`billing_erased/${hash(uid)}`),
      ]);
      if (erased) throw new BillingError('account_deleted',401);
      if (!account || account.accountToken !== context.accountToken) throw new BillingError('account_changed',409);
      if (previous || oldPromo || (kind === 'trial' && oldTrial)) return {result:'alreadyRedeemed'};
      const current = summarize(account.grants, now);
      if (kind === 'trial' && current.tier === 'premium') return {result:'alreadyPremium'};
      if (kind === 'waitlist' && (!waitlist || current.tier === 'premium')) return {result:'notEligible'};
      let days = kind === 'trial' ? 7 : 90;
      if (kind === 'promo') {
        if (!promo) return {result:'notFound'};
        if (promo.active !== true) return {result:'inactive'};
        if (promo.expires_at != null && (!Number.isFinite(Date.parse(promo.expires_at)) || Date.parse(promo.expires_at) <= now.getTime())) return {result:'expired'};
        if (promo.max_redemptions != null && (!Number.isSafeInteger(promo.max_redemptions) || promo.max_redemptions < 0)) throw new BillingError('invalid_promo');
        if (promo.redeemed_count != null && (!Number.isSafeInteger(promo.redeemed_count) || promo.redeemed_count < 0)) throw new BillingError('invalid_promo');
        if (promo.max_redemptions != null && (promo.redeemed_count ?? 0) >= promo.max_redemptions) return {result:'limitReached'};
        if (!Number.isInteger(promo.grants_days) || promo.grants_days < 1 || promo.grants_days > 366) throw new BillingError('invalid_promo');
        days = promo.grants_days;
      }
      const base = kind === 'promo' ? Math.max(now.getTime(), Date.parse(current.expires_at ?? '') || 0) : now.getTime();
      const grants = {...account.grants, promotional: {source: kind === 'trial' ? 'free_trial' : 'promo_code',
        expires_at: new Date(base + days * 86400000).toISOString(), will_renew:false, product_id:null, billing_period:null}};
      const entitlement = summarize(grants, now);
      tx.set(accountPath, {...account, grants});
      tx.set(ledgerPath, {claimed_at:now.toISOString()});
      tx.set(`users/${uid}/verifiedSubscription/current`, entitlement);
      if (kind === 'trial') tx.set(`users/${uid}/freeTrial/current`, {claimed_at:now.toISOString()});
      if (kind === 'promo') {
        tx.set(`promoCodes/${normalizedCode}`, {...promo, redeemed_count:(promo.redeemed_count ?? 0)+1});
        tx.set(`users/${uid}/redeemedPromoCodes/${normalizedCode}`, {redeemed_at:now.toISOString()});
      }
      return {result:'success', grantsDays:days, entitlement};
    });
  }
}
