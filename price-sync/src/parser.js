const hosts = new Set(['www.carrefouregypt.com', 'spinneys-egypt.com', 'baladyfarms.co', 'gourmetegypt.com', 'zadnaeg.com', 'www.talabat.com']);
export function safeUrl(value) {
  const u = new URL(value);
  if (u.protocol !== 'https:' || !hosts.has(u.hostname) || u.username || u.password || u.port || u.hash) throw Error('unapproved_url');
  if (u.search && !(u.hostname === 'www.talabat.com' && u.pathname.startsWith('/egypt/restaurant/') && [...u.searchParams].length === 1 && /^\d+$/.test(u.searchParams.get('aid') ?? ''))) throw Error('unapproved_query');
  return u;
}
const normalize = s => s.toLowerCase().replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
export function parseObservation(row, evidence, now = new Date()) {
  safeUrl(row.product_url);
  const {title, text, available} = evidence;
  if (!title || !available || /captcha|access denied|verify you are human/i.test(text)) throw Error('unavailable_or_blocked');
  const wanted = normalize(row.product).split(' ').filter(s => s.length > 2 && !/^\d+$/.test(s));
  const actual = normalize(title);
  const brand = normalize(row.brand ?? '');
  if (brand && normalize(row.product).includes(brand) && !actual.includes(brand)) throw Error('brand_changed');
  if (!wanted.length || wanted.filter(s => actual.includes(s)).length / wanted.length < .8) throw Error('identity_changed');
  // A title/pack discrepancy is a review, never silently assigned the old unit.
  if (row.pack_unit === 'piece') {
    const expected = row.pack_quantity;
    if (!(expected === 2 && /per two|pair/i.test(title)) && !(expected === 1 && /per one|1\s*(?:piece|kilo)/i.test(title))) throw Error('unverified_piece_count');
  } else {
    const packText = evidence.packText ?? title;
    const matches = [...packText.matchAll(/(\d+(?:\.\d+)?)\s*(kg|kgs|kilo|gm|g|grams?|ml|litres?|liters?|ltr|l)\b/gi)];
    if (matches.length !== 1 || /\d\s*[-–]\s*\d|\d\s*[x×]\s*\d/i.test(title)) throw Error('ambiguous_pack');
    const [, number, unit] = matches[0];
    const kind = /^(ml|l|litres?|liters?|ltr)$/i.test(unit) ? 'l' : 'kg';
    const quantity = Number(number) / (/^(g|gm|grams?|ml)$/i.test(unit) ? 1000 : 1);
    if (kind !== row.pack_unit || Math.abs(quantity - row.pack_quantity) > .00001) throw Error('pack_changed');
  }
  // Evidence is isolated to the primary product, never the full recommendations page.
  const afterTitle = text.slice(Math.max(0, text.toLowerCase().indexOf(title.toLowerCase()) + title.length));
  const money = [...afterTitle.matchAll(/(?:EGP|LE)\s*([\d,]+(?:\s*\.\s*\d{1,3})?)|([\d,]+(?:\.\d{1,3})?)\s*(?:EGP|LE)\b/gi)];
  if (!money.length) throw Error('missing_price');
  const values = [...new Set(money.map(m => Number((m[1] ?? m[2]).replace(/[\s,]/g, ''))))];
  // Multiple prices may be a sale, a unit rate, or another variant: hold for review.
  if (values.length !== 1) throw Error('ambiguous_price');
  const price = values[0];
  if (!Number.isFinite(price) || price <= 0 || price / row.price_egp < .55 || price / row.price_egp > 1.8) throw Error('price_requires_review');
  const expiry = afterTitle.match(/Ends in \d+ hrs?/i)?.[0];
  return {...row, price_egp: price, checked_at_utc: now.toISOString(), market_area: 'Public Egyptian listing; delivery area not selected', evidence: 'scheduled_visible_listing', price_type: /sale|promotion|discount|\boff\b/i.test(afterTitle) ? 'promotion' : 'regular', promotion_expiry_display: expiry ?? '', rankable: false};
}
