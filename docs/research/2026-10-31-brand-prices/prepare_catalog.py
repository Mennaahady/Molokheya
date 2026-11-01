"""Normalize the captured, visible listings; never fetch, publish, or seed data."""
import csv
import json
import re
from collections import Counter, defaultdict
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path

ROOT = Path(__file__).parent

def words(text):
    return re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()

BRANDS = {
    'Almazag': ['almazag', 'el mazag', 'elmazag', 'al mazag'],
    'Al Doha': ['al doha', 'el doha', 'aldoha', 'al-doha'],
    'Al Zaeem': ['alzaeem', 'al zaeem', 'zaeem', 'elzaeem'],
    'El Saa': ['el saa', 'elsaa'], 'Rehana': ['rehana'],
    'Darahem': ['darahem'], 'Zamzam': ['zamzam'], 'Dayma': ['dayma'],
    'El Matbakh': ['el matbakh elmasry', 'el-matbakh', 'elmatbakh'],
    'Lametna': ['lametna'], 'Ahl Alqema': ['ahl alqema'],
    'Kher Misr': ['kher misr'], 'Al Aseel': ['al aseel', 'al asil'],
    'Crystal': ['crystal'], 'Afia': ['afia'], 'Slite': ['slite'],
    'Halla': ['halla'], 'Helwa': ['helwa'], 'Smart': ['smart'],
    'Zaza': ['zaza'], 'Hanady': ['hanady'], 'Hedeya': ['hedeya'],
    'Qaleya': ['qaleya'], 'Sunny': ['sunny'], 'Hayat': ['hayat'],
    'Regina': ['regina'], 'El Maleka': ['el maleka', 'elmaleka', 'el-maleka'],
    'Italiano': ['italiano'], 'Venecia': ['venecia'],
    'Delicia Masreya': ['delicia masreya'], 'Barilla': ['barilla'],
    'Panzani': ['panzani'], 'De Cecco': ['de cecco'],
    'Divella': ['divella'], 'Molino': ['molino'],
    'Abu Auf': ['abu auf'], 'Bab El Sham': ['bab el sham', 'bab elsham'],
    'Haj Arafa': ['haj arafa', 'hag arafa'], 'Imtenan': ['imtenan'],
    'Green Valley': ['green valley'], 'Ragab El Attar': ['ragab el attar', 'ragabattar'],
    'Heinz': ['heinz'], 'Harvest': ['harvest'], 'Ranvito': ['ranvito'],
    'Wadi Food': ['wadi food'], 'Gardeno': ['gardeno'],
    'Juhayna': ['juhayna'], 'Almarai': ['almarai'], 'Lamar': ['lamar'],
    'Bekhero': ['bekhero', 'juhayna bekhero'], 'Dina Farms': ['dina farms'],
    'The Milkman': ['the milkman'], 'Labanita': ['labanita'],
    'Lurpak': ['lurpak'], 'President': ['president'], 'Fern': ['fern'],
    'Anchor': ['anchor'], 'Elle & Vire': ['elle vire', 'elle and vire'],
    'Katilo': ['katilo'], 'Haloub': ['haloub'],
    'Al Khair': ['al khair', 'alkhair'], 'Nour': ['nour'],
    'Cooks': ['cooks', 'cook s'], 'Dreem': ['dreem'],
    'Tag El Melouk': ['tag el melouk'], 'Holw Elsham': ['holw elsham', 'h elsham'],
    'Pakmaya': ['pakmaya'], 'Angel': ['angel'], 'Saf Instant': ['saf instant'],
    'Hero Delicia': ['hero delicia'], 'Ganna': ['ganna'], 'Isis': ['isis'],
    'El Bawadi': ['el bawadi'], 'El Rashidi El Mizan': ['el rashid el mizan', 'el rashidi el mizan'],
    'Sinai Turquoise': ['sinai turquoise'], 'Gold Sesame': ['gold sesame'],
    'Royal': ['royal'], 'Healthy Choice': ['healthy choice'],
    'My Choice': ['my choice'], 'Premium': ['premium'], 'Smart Eggs': ['smart eggs'],
    'Montana': ['montana'], 'Mntra Gardens': ['mntra gardens'],
    'Green House': ['green house'], 'Shahrazad': ['shahrazad'],
    'Americana': ['americana'], 'Basma': ['basma'], 'Sunbulah': ['sunbulah'],
    'Great Foods': ['great foods'], 'Bravo': ['bravo'], 'Chtaura': ['chtaura'],
    'Rosella': ['rosella'], 'Obour Land': ['obour land'], 'Avanti': ['avanti'],
    'Yamama': ['yamama'], 'Choice': ['choice'], 'California Garden': ['california garden'],
    'A.M.R': ['a m r', 'amr'], 'Green\'s': ['green s'],
    'Rich Land': ['rich land'], 'Value': ['value'], 'Borges': ['borges'],
    'Zitouna': ['zitouna', 'zitona'], 'Nile Garden': ['nile garden'],
    'Terra Delyssa': ['terra delyssa'], 'Domaine Natroun': ['domaine natroun'],
    'Egy Sun': ['egy sun'], 'Al Walimah': ['al walimah'], 'Tilda': ['tilda'],
}
ALIASES = sorted([(words(a), b) for b, aa in BRANDS.items() for a in aa], reverse=True, key=lambda x: len(x[0]))

def brand_for(name):
    value = words(name)
    return next((brand for alias, brand in ALIASES if value == alias or value.startswith(alias + ' ')), None)

def classify(name, contexts):
    s = name.lower()
    # Positive product matching matters: search pages contain unrelated results.
    if re.search(r'\b(?:biscuits?|cookies?|wafers?|shampoo|shower|facial|body|soap|hair|deodorant|detergent|perfume|mouthwash|lotion|chocolate)\b|cream cheese|peanut butter', s):
        return None
    if 'sunflower' in s and 'oil' in s and not re.search(r'spray|mixed|blend|plus', s):
        return 'vegetable_oil', 'sunflower_oil'
    if 'extra virgin olive oil' in s:
        return 'olive_oil', 'extra_virgin_olive_oil'
    if 'tomato paste' in s and not re.search(r'\bbeans\b|ready|with (?:oil|sauce)', s):
        return 'tomato_paste', 'tomato_paste'
    if re.search(r'egyptian.*rice|white rice', s) and not re.search(r'basmati|long grain|brown|ready|easy|kabssa|sayadia|mahshi', s):
        return 'rice', 'egyptian_white_rice'
    if 'egyptian_rice' in contexts and re.search(r'\brice\b', s) and not re.search(r'basmati|long grain|brown|ready|easy|kabssa|sayadia|mahshi', s):
        return 'rice', 'egyptian_white_rice'
    if re.search(r'\bsugar\b', s) and not re.search(r'brown|icing|powder|diet|stevia|free|substitute|vanilla|coconut|date|demerara|cane|cube|stick|cereal|wheat', s):
        return 'sugar', 'white_sugar'
    if 'flour' in s and not re.search(r'corn|rice|almond|coconut|chickpea|oat|whole|wheat bran|self|cake|bread|pizza|pancake', s):
        return 'flour', 'white_wheat_flour'
    if re.search(r'full (cream|fat).*\bmilk\b|\bmilk\b.*full (cream|fat)', s) and not re.search(r'powder|condensed|evaporated|flavour|flavor|lactose|mix|yogurt|yoghurt', s):
        return 'milk', 'full_cream_milk'
    if re.search(r'natural (yogurt|yoghurt)|plain (yogurt|yoghurt)', s) and not re.search(r'greek|lite|light|fat free|skim|drink', s):
        return 'yogurt', 'plain_yogurt'
    if re.search(r'unsalted butter', s) and not re.search(r'mixed|vegetable|blend|margarine', s):
        return 'butter', 'unsalted_dairy_butter'
    if 'ghee' in s and re.search(r'natural|balady|baladi|pure butter', s) and not re.search(r'vegetable|mixed|blend', s):
        return 'ghee_samna', 'dairy_ghee'
    if re.search(r'\bsalt\b', s) and re.search(r'iodized|table|refined', s) and not re.search(r'pink|himalayan|sea |low sodium|flavor|flavour|lemon|garlic|onion|celery|pepper|light|herb', s):
        return 'salt', 'plain_table_salt'
    if 'cumin' in s and re.search(r'ground|powder', s):
        return 'cumin', 'ground_cumin'
    if 'black pepper' in s and re.search(r'ground|powder', s):
        return 'black_pepper', 'ground_black_pepper'
    if 'coriander' in s and re.search(r'ground|powder', s):
        return 'coriander_ground', 'ground_coriander'
    if 'cardamom' in s and not re.search(r'ground|powder|tea|coffee|mix|flavor|flavour', s):
        return 'cardamom', 'whole_cardamom'
    if 'cinnamon' in s and 'stick' in s:
        return 'cinnamon_stick', 'cinnamon_sticks'
    if 'chili' in s and 'flakes' in s:
        return 'chili_flakes', 'chili_flakes'
    if 'bay leaves' in s:
        return 'bay_leaves', 'bay_leaves'
    if 'rose water' in s:
        return 'rose_water', 'culinary_rose_water'
    if re.search(r'corn starch|cornstarch', s):
        return 'cornstarch', 'cornstarch'
    if re.search(r'\b(tahina|tahini)\b', s) and not re.search(r'halva|halawa|hummus|chickpea|sauce|salad|beans', s):
        return 'tahini', 'plain_tahini'
    if 'honey' in s and 'clover' in s and not re.search(r'royal|propolis|blend|mix', s):
        return 'honey', 'clover_honey'
    if 'white vinegar' in s:
        return 'vinegar', 'white_vinegar'
    if 'semolina' in s and not re.search(r'mix|cake', s):
        return 'semolina', 'semolina'
    if 'raisins' in s and not re.search(r'coated|mix|cereal|oat|chocolate', s):
        return 'raisins', 'raisins'
    if re.search(r'desiccated coconut|shredded coconut|grated coconut', s):
        return 'desiccated_coconut', 'desiccated_coconut'
    if s == 'haj arafa coconut fine':
        return 'desiccated_coconut', 'coconut_form_unverified'
    if 'mixed nuts' in s and not re.search(r'dates|bar\b|granola|roast', s):
        return 'nuts_mixed', 'mixed_nuts_composition_unverified'
    if 'wheat grains' in s:
        return 'wheat_berries', 'dry_wheat_grains'
    if 'baking powder' in s and 'cake chef' not in s:
        return 'baking_powder', 'baking_powder'
    if 'yeast' in s and 'instant' in s:
        return 'yeast', 'instant_dry_yeast'
    if re.search(r'raw sesame|sesame seeds', s) and not re.search(r'roast|mix|oil', s):
        return 'sesame_seeds', 'raw_sesame'
    if 'molokhia' in s and 'frozen' in s:
        return 'molokhia_leaves', 'frozen_molokhia'
    if 'okra' in s and re.search(r'frozen|montana|basma', s):
        grade = 'extra' if 'extra' in s else ('fine' if 'fine' in s else ('number_1' if re.search(r'number 1|no\.? ?1', s) else 'unspecified_grade'))
        return 'okra', 'frozen_okra_' + grade
    if re.search(r'\beggs\b', s) and not re.search(r'organic|omega|quail|duck|free range|baladi|balady', s):
        return 'eggs', 'white_eggs' if 'white' in s else ('red_eggs' if 'red' in s else 'eggs_unspecified')
    if 'soft white' in s and 'cheese' in s and not re.search(r'flavo|olive|pepper|chili', s):
        return 'white_cheese', 'soft_white_cheese'
    if re.search(r'gollash|golash|gulash|filo pastry|phyllo', s) and not re.search(r'filled|ready', s):
        return 'phyllo_dough', 'phyllo_dough'
    if 'freekeh' in s:
        return 'freekeh', 'dry_freekeh'
    if 'bulgur' in s:
        return 'bulgur', 'dry_bulgur'
    if 'lentil' in s and not re.search(r'soup|snack|pasta', s):
        if 'yellow' in s:
            return 'brown_lentils', 'yellow_lentils_substitution_only'
        if 'brown' in s:
            return 'brown_lentils', 'whole_lentils'
        if 'whole' in s:
            return 'brown_lentils', 'whole_lentils_unspecified'
    if re.search(r'black eyed (peas|beans)', s) and not re.search(r'ready|canned|cooked|sauce', s):
        return 'black_eyed_peas_dried', 'dry_black_eyed_peas'
    if 'fava beans' in s and re.search(r'dried|darahem|zaeem|doha|rehana|dayma', s):
        return 'fava_beans_dried', 'dry_fava_beans'
    if 'white beans' in s and re.search(r'dried|darahem|zaeem|doha|rehana|dayma|haj arafa', s):
        return 'white_beans_dried', 'dry_white_beans'
    if re.search(r'chick ?peas', s) and ' with ' not in s and ('ready to eat' in s or s.startswith(('harvest', 'california garden', 'a. m. r'))):
        return 'chickpeas_canned', 'canned_chickpeas_gross_weight'
    if 'pasta' in s and not re.search(r'whole wheat|gluten|egg|instant|filled|sauce|lasagn', s):
        if 'vermicelli' in s:
            return 'vermicelli', 'vermicelli'
        if re.search(r'orzo|risoni|rice pasta', s):
            return 'orzo_pasta', 'orzo_pasta'
        for token, shape in [('spaghetti', 'spaghetti'), ('elbow', 'elbow'), ('small rings', 'small_rings'), ('penne', 'penne')]:
            if token in s:
                return 'pasta_macaroni', 'pasta_' + shape
    return None

PACK_RE = re.compile(r'(\d+(?:\.\d+)?)\s*(kilograms?|kg|grams?|gm|gr|g|millilit(?:er|re)s?|ml|lit(?:er|re)s?|l|k)\b', re.I)

def parse_pack(name, display, group):
    if group.endswith('eggs') or group == 'eggs_unspecified':
        m = re.search(r'(\d+)\s*(?:eggs|pieces|pcs|count)\b', name, re.I)
        return (float(m[1]), 'piece', 'title') if m else (None, None, None)
    title_matches = list(PACK_RE.finditer(name))
    m = title_matches[-1] if title_matches else None
    basis = 'title'
    if not m:
        # Use a standalone pack-size line only, never a price or delivery time.
        lines = [x.strip() for x in display.splitlines()]
        m = next((PACK_RE.fullmatch(x) for x in lines if PACK_RE.fullmatch(x)), None)
        basis = 'listing_pack_label'
    if not m:
        return None, None, None
    amount = float(m[1])
    u = m[2].lower()
    unit = 'g' if u.startswith('g') else ('kg' if u in ('kg', 'k') or u.startswith('kilo') else ('ml' if u.startswith('m') else 'l'))
    # Multipacks must use the total quantity, not the size of one inner pack.
    counts = re.search(r'(?:-\s*|x\s*)(\d+)\s*(?:count|pieces|packs|pcs)\b', name, re.I)
    if counts:
        amount *= int(counts[1])
    if unit == 'g':
        return amount / 1000, 'kg', basis
    if unit == 'ml':
        return amount / 1000, 'l', basis
    return amount, unit, basis

raw = json.loads((ROOT / 'source_observations.json').read_text(encoding='utf-8'))
unique = {}
contexts = defaultdict(set)
for page in raw['pages']:
    for row in page['rows']:
        key = (page['source'], page['area'], row.get('url'))
        contexts[key].add(page['group'])
        unique[key] = (page, row)

products, review, excluded = [], [], Counter()
for key, (page, row) in unique.items():
    name, display = row.get('name') or '', row.get('display') or ''
    kind = classify(name, contexts[key])
    if not kind:
        excluded['unrelated_or_unmatched_product'] += 1
        continue
    ingredient_id, group = kind
    brand = brand_for(name)
    if not brand:
        excluded['brand_not_identified'] += 1
        continue
    if re.search(r'combo|\+|\bfree\b', name, re.I):
        excluded['bundle_or_free_item_changes_pack'] += 1
        continue
    if page['source'] == 'Carrefour Egypt':
        match = re.search(r'EGP\s*([\d,]+(?:\.\d+)?)', display)
        availability = any(b.get('label') == 'Add to cart' and not b.get('disabled') for b in row.get('cartButtons', []))
    else:
        match = re.search(r'([\d,]+(?:\.\d+)?)\s*EGP', display)
        availability = any(b.get('label') == 'increment' and not b.get('disabled') for b in row.get('cartButtons', []))
    if not match:
        excluded['no_visible_price'] += 1
        continue
    price = float(match[1].replace(',', ''))
    amount, unit, pack_basis = parse_pack(name, display, group)
    flags = []
    if 'organic' in name.lower():
        flags.append('organic_variant_compare_separately')
    if group == 'mixed_nuts_composition_unverified':
        flags.append('nut_mix_composition_and_roasting_unverified')
    if group == 'coconut_form_unverified':
        flags.append('dry_coconut_form_and_sweetening_unverified')
    if amount is None or amount <= 0:
        flags.append('pack_size_missing')
    if 'Location not confirmed' in page['area']:
        flags.append('delivery_area_not_confirmed')
    if not availability or 'out of stock' in display.lower():
        flags.append('stock_not_confirmed')
    if '_substitution_only' in group:
        flags.append('different_ingredient_variant')
    if 'canned_chickpeas' in group:
        flags.append('gross_can_weight_only_drained_weight_unknown')
    if 'unspecified' in group:
        flags.append('grade_or_variant_unspecified')
    # Reject contradictory pack labels instead of resolving the discrepancy by guessing.
    title_pack = parse_pack(name, '', group)
    body_pack = parse_pack('', display, group)
    if title_pack[0] and body_pack[0] and title_pack[1] != body_pack[1]:
        flags.append('conflicting_pack_units')
    if title_pack[0] and body_pack[0] and title_pack[1] == body_pack[1] and not re.search(r'count|pieces|packs|pcs', name, re.I) and abs(title_pack[0] - body_pack[0]) > 0.00001:
        flags.append('conflicting_pack_sizes')
    sale = '%' in display
    item = dict(ingredient_id=ingredient_id, comparison_group=group, brand=brand,
                product=name, pack_quantity=amount, pack_unit=unit,
                price_egp=price, unit_price_egp=float((Decimal(str(price)) / Decimal(str(amount))).quantize(Decimal('0.0001'), rounding=ROUND_HALF_UP)) if amount else None,
                price_type='promotion' if sale else 'displayed_price_no_promotion_badge',
                promotion_expiry_display=next((s for s in display.splitlines() if 'Ends in' in s), None),
                seller=page['source'], market_area=page['area'],
                checked_at_utc=page['checked_at_utc'], source_last_updated_at=None,
                product_url=row['url'], source_page_url=page['page_url'],
                evidence='visible_live_browser_listing', pack_evidence=pack_basis,
                stock_signal='enabled_cart_action' if availability else 'unconfirmed',
                flags=flags, recommendation_status='not_assessed')
    (review if flags else products).append(item)

# Identical display names with different prices/SKUs may hide a packaging
# difference. Keep them out of rankings until the product pages explain it.
same_name = defaultdict(list)
for item in products:
    same_name[(item['seller'], item['market_area'], words(item['product']))].append(item)
ambiguous = set()
for items in same_name.values():
    if len({p['price_egp'] for p in items}) > 1:
        for p in items:
            p['flags'].append('same_title_different_sku_price_needs_review')
            review.append(p)
            ambiguous.add(id(p))
products = [p for p in products if id(p) not in ambiguous]
units_by_group = defaultdict(set)
for item in products:
    units_by_group[item['comparison_group']].add(item['pack_unit'])
if any(len(units) > 1 for units in units_by_group.values()):
    raise ValueError('Mixed units in a comparison group; review classification before publishing the research.')
products.sort(key=lambda p: (p['ingredient_id'], p['comparison_group'], p['unit_price_egp'], p['brand'], p['seller']))
out = dict(checked_on=raw['checked_on'], target_area=raw['target_area'],
           scope='Research snapshot of checked listings; not an Egypt-wide minimum or maximum.',
           status='Not published or imported into recipe cost estimates.',
           interpretation='Unit prices compare package contents only. Delivery fees, discounts at checkout, quality, and recipe yield are not assessed.',
           products=products, needs_review=review,
           stats=dict(raw_rows=sum(len(p['rows']) for p in raw['pages']),
                      unique_seller_area_urls=len(unique), accepted_observations=len(products),
                      review_observations=len(review),
                      ingredient_ids=sorted(set(p['ingredient_id'] for p in products)),
                      excluded_reasons=dict(excluded)))
(ROOT / 'brand_prices.json').write_text(json.dumps(out, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
fields = ['ingredient_id', 'comparison_group', 'brand', 'product', 'pack_quantity', 'pack_unit', 'price_egp', 'unit_price_egp', 'price_type', 'seller', 'market_area', 'checked_at_utc', 'product_url', 'flags']
for filename, rows in [('brand_prices.csv', products), ('needs_review.csv', review)]:
    with (ROOT / filename).open('w', encoding='utf-8-sig', newline='') as file:
        writer = csv.DictWriter(file, fieldnames=fields, extrasaction='ignore')
        writer.writeheader()
        writer.writerows({**row, 'flags': '; '.join(row['flags'])} for row in rows)
print(json.dumps(out['stats'], indent=2))

def pack_label(item):
    q, u = item['pack_quantity'], item['pack_unit']
    if u == 'kg' and q < 1:
        return f'{q * 1000:g} g'
    if u == 'l' and q < 1:
        return f'{q * 1000:g} ml'
    return f'{q:g} {u}'

def product_link(item):
    return f"[{item['brand']} {pack_label(item)}]({item['product_url']})"

groups = defaultdict(list)
for item in products:
    groups[item['comparison_group']].append(item)
report = [
    '# Brand price research: Cairo and Giza', '',
    'Checked on 31 October 2026 using live retailer pages in the browser. This is a research snapshot, not a live price feed or a promise of the lowest/highest price in the market.', '',
    f"The cleaned set contains **{len(products)} price observations**, covering **{len(out['stats']['ingredient_ids'])} ingredient IDs**, **{len(set(p['brand'] for p in products))} brand labels matched from published titles**, and **{len(set(p['product_url'] for p in products))} distinct listing URLs**. Another **{len(review)} observations** require review and are excluded below.", '',
    '## Scope and interpretation', '',
    '- Carrefour Egypt: the site displayed Maadi, Cairo. Spinneys Egypt: Maadi/Old Maadi and Dokki/El Messaha Square were selected as sample delivery areas. These are research samples, not the user\'s personal addresses.',
    '- Each price below was visible in a browser at the recorded UTC timestamp. Search-result snippets were used to locate pages, but not as the accepted price evidence. Retailers do not expose a reliable last-price-change timestamp.',
    '- Stock is inferred only from an enabled add-to-cart/increment action. No purchase, checkout, account creation, or physical shelf inspection was performed.',
    '- Package prices include whatever the listing displayed. Delivery charges and account-specific/cart discounts are excluded. A promotion badge is recorded separately; a missing badge does not prove a price is permanent.',
    '- Unit prices use total pack weight/volume/count, including multipacks. Different pasta shapes, oil types, okra grades, and dairy/vegetable ghee are not combined.',
    '- Brand/product matching uses the published title. Quality, safety, label composition, tomato-paste concentration, and freshness have not been independently assessed. No product is endorsed or recommended from price alone.',
    '- Canned chickpeas without drained weights, contradictory pack labels, unspecified variants, and ambiguous duplicate product titles are held in `needs_review.csv`.',
    '- These records have not changed recipe cost estimates, Firestore, or the preview app. The older price-check workflow computes ingredient shelf medians; these brand observations are a separate research source.', '',
    '## Files', '',
    '- `brand_prices.csv`: cleaned observations, unit prices, links, sellers, sample areas, and timestamps.',
    '- `brand_prices.json`: the same records plus review records and collection statistics.',
    '- `needs_review.csv`: observations excluded from rankings and the reason.',
    '- `source_observations.json`: factual product/title/price evidence captured from the visible pages, including unrelated search results that were subsequently filtered.',
    '- `prepare_catalog.py`: repeatable local normalization; reads the captured file and does not fetch or publish anything.', '',
    '## Lowest and highest unit prices among the checked matching listings', '',
    'The range is across the observed pack sizes and sample areas. The largest pack can have the lowest unit price but a much larger cash outlay. A dagger (†) marks a listing with a visible promotion badge. A group with one brand is an observation, not a meaningful brand comparison.', '',
    '| Comparable product group | Brands / observations | Lowest unit price found | Highest unit price found |',
    '|---|---:|---|---|',
]
for group, items in sorted(groups.items()):
    low, high = min(items, key=lambda p: p['unit_price_egp']), max(items, key=lambda p: p['unit_price_egp'])
    def cell(p):
        mark = ' †' if p['price_type'] == 'promotion' else ''
        unit_price = Decimal(str(p['unit_price_egp'])).quantize(Decimal('0.01'), rounding=ROUND_HALF_UP)
        return f"{unit_price} EGP/{p['pack_unit']}: {product_link(p)}{mark}, pack {p['price_egp']:.2f} EGP ({p['seller']})"
    report.append(f"| {group.replace('_', ' ')} | {len(set(p['brand'] for p in items))} / {len(items)} | {cell(low)} | {cell(high)} |")
report += ['', '## Before using the data in meal pages', '',
           'Keep these as dated research records until refresh and expiry behavior is implemented. Recheck prices and availability before displaying purchase recommendations. Compare matching product variants and realistic pack sizes; show the reason behind any price-based suggestion. Retain seller links and observed dates for traceability. No affiliate relationships or paid rankings were introduced.', '']
(ROOT / 'README.md').write_text('\n'.join(report), encoding='utf-8')
