export class EntitlementLookupError extends Error {
  override readonly name = "EntitlementLookupError";

  constructor(readonly status: number) {
    super(`entitlement lookup failed with status ${status}`);
  }
}

type FirestoreValue = { stringValue?: string; nullValue?: null; booleanValue?: boolean; integerValue?: string };
export type FirestoreFields = Record<string, FirestoreValue | undefined>;

/**
 * Same test as `Entitlement.isActive` in the app (premium and not expired),
 * with one deliberate difference: an expiry that will not parse fails
 * closed here, where the app treats it as no expiry.
 */
export function planIsActive(fields: FirestoreFields, now: Date): boolean {
  if (fields.verification_version?.integerValue !== "1" || fields.tier?.stringValue !== "premium") return false;
  const expires = fields.expires_at?.stringValue;
  if (expires === undefined) return false;
  const time = Date.parse(expires);
  if (Number.isNaN(time)) return false;
  return time > now.getTime();
}

export async function isPlus(opts: {
  projectId: string;
  uid: string;
  idToken: string;
  now: Date;
  fetchImpl?: typeof fetch;
}): Promise<boolean> {
  const url =
    `https://firestore.googleapis.com/v1/projects/${opts.projectId}` +
    `/databases/(default)/documents/users/${encodeURIComponent(opts.uid)}/verifiedSubscription/current`;
  const response = await (opts.fetchImpl ?? fetch)(url, {
    headers: { authorization: `Bearer ${opts.idToken}` },
  });
  if (response.status === 404) return false;
  if (!response.ok) throw new EntitlementLookupError(response.status);
  const body = (await response.json()) as { fields?: FirestoreFields };
  return planIsActive(body.fields ?? {}, opts.now);
}
