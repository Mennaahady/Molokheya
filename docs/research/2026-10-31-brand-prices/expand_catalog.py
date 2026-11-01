"""Expand the dated snapshot from captured DOM evidence, without network writes.

Usage: python expand_catalog.py <target checkout>
Original observations stay unchanged. Ambiguous variants remain unranked or
excluded. Existing ingredient estimates are never promoted to brand offers.
"""
import json
import re
import sys
from pathlib import Path
from collections import Counter

HERE = Path(__file__).parent
ROOT = Path(sys.argv[1])
ASSET = ROOT / 'app/assets/data/brand_prices.json'
namespace = {'__file__': str(HERE / 'prepare_catalog.py')}
exec((HERE / 'prepare_catalog.py').read_text(encoding='utf8').split('raw = json.loads')[0], namespace)
old_brand = namespace['brand_for']
old_pack = namespace['parse_pack']
original = json.loads((HERE / 'brand_prices.json').read_text(encoding='utf8'))
extra = json.loads((HERE / 'additional_observations.json').read_text(encoding='utf8'))
catalog = json.loads(ASSET.read_text(encoding='utf8'))
labels = catalog['group_labels']

NEW_BRANDS = ['Green Life', 'Fresh Farm', 'Taste Pure', 'Elleheimy', 'Ocean Bite', 'Ocean Bites',
    'Sea Cube', 'Bahary', '10/10', 'Mafaza', 'Shahd', 'El Abed', 'Mitco', 'Oscar', 'Dobella',
    'Rich Bake', 'Deli Sun', 'Delisun', 'Sun Shine', 'Sunshine', 'Rose', 'Aqua', 'Daria', 'Hafsa',
    'Wadi Food', 'Rich Land', 'Shaykhon', 'Kikkoman', 'Yamama', 'Tai Hua', 'Haday', 'Choice',
    'Beuotat Food', 'Beuotat', 'Sofra', 'Green Line', 'Carrefour', 'Mafa', 'Isis', 'Tusca',
    'Crystal', 'Pico', 'Bedaya', 'Ready', 'Spinneys', 'Obour Land', 'Panda', 'Domty', 'Ragab El Attar',
    'Atyab', 'Halwani Bros', 'Halwani', 'Temry', 'Don Lopez', 'Tiara', 'Masreya',
    'Farm Cheese', 'Farmcheese', 'Belco', 'Tabarak', 'Tabark', 'Top Crops', 'Nabat',
    'Castania', 'Dolphin', 'Breadway', 'Mission', 'Givrex', 'Tolido', 'Haj Arfa']

def brand(name):
    lowered=name.lower().strip()
    if lowered.startswith('royal gala'): return 'Unbranded'
    for b in sorted(NEW_BRANDS,key=len,reverse=True):
        if lowered.startswith(b.lower()):
            return {'Sun Shine':'Sunshine','Delisun':'Deli Sun','Ocean Bite':'Ocean Bites',
                    'Beuotat Food':'Beuotat','Ready':'Unbranded','Haj Arfa':'Haj Arafa',
                    'Halwani Bros':'Halwani','Farmcheese':'Farm Cheese','Tabark':'Tabarak'}.get(b,b)
    return old_brand(name) or 'Unbranded'

def kind(i, group, en, ar, rankable=True):
    labels[group]={'en':en,'ar':ar}
    return i,group,rankable

def classify(name):
    n=name.lower()
    # Never infer an ingredient from a flavor or a mixed/prepared dish.
    if re.search(r'\b(luncheon|burger|kofta|marinade|chocolate|biscuit|wafer|tea|candy|gum|cleaner|baby food|cat food|stuffed|chips|soup|sauce)\b',n) and 'soy sauce' not in n:
        return None
    if re.search(r'\bpasta\b',n) and not re.search(r'whole|gluten|with |sauce|oat|light',n):
        if re.search(r'orzo|risoni|pasta rice|rice pasta',n):
            return kind('orzo_pasta','orzo_pasta','Orzo pasta','لسان عصفور')
        if 'spaghetti' in n:
            return kind('pasta_spaghetti','pasta_spaghetti','Spaghetti','مكرونة إسباجتي')
    if re.search(r'baladi bread',n) and not re.search(r'barley|sourdough',n):
        return kind('bread_baladi','baladi_bread','Baladi bread','عيش بلدي')
    if 'kunafa' in n and n.startswith('sofra'):
        return kind('kunafa_dough','kunafa_dough','Kunafa dough','عجينة كنافة')
    if re.search(r'date paste|dates paste|ajwa paste|agwa paste',n):
        return kind('date_paste','date_paste','Date paste','عجوة')
    if 'coconut fine' in n or 'desiccated coconut' in n:
        return kind('desiccated_coconut','coconut_fine','Fine coconut, check sweetening','جوز هند ناعم، راجع التحلية',False)
    if 'pine nuts' in n:
        return kind('pine_nuts','pine_nuts','Pine nuts','صنوبر')
    if 'mixed nuts' in n and not re.search(r'fingers|bar|with ',n):
        return kind('nuts_mixed','mixed_nuts','Mixed nuts, blends vary','مكسرات مشكلة، الخلطات مختلفة',False)
    if re.search(r'sahlab|sahalb',n):
        group='sahlab_nuts' if 'nuts' in n else 'sahlab_plain'
        return kind('sahlab_powder',group,'Sahlab mix with nuts' if 'nuts' in n else 'Sahlab mix',
                    'خلطة سحلب بالمكسرات' if 'nuts' in n else 'خلطة سحلب',False)
    if 'roumy' in n and 'cheese' in n and not re.search(r'spread|flavor|flavour|feta|with',n):
        return kind('cheese_roumy','roumy_cheese','Roumy cheese','جبنة رومي')
    if 'mozzarella' in n and 'cheese' in n and not re.search(r'mix|flavor|with',n):
        return kind('mozzarella','mozzarella_shredded' if 'shredded' in n else 'mozzarella_other',
                    'Shredded mozzarella' if 'shredded' in n else 'Mozzarella, check form',
                    'موتزاريلا مبشورة' if 'shredded' in n else 'موتزاريلا، راجع النوع','shredded' in n)
    if 'tortilla' in n and not re.search(r'rolled dry|chips|spice|chia|flax',n):
        form='corn' if 'corn' in n else 'whole_wheat' if 'whole wheat' in n else 'wheat'
        return kind('tortilla_wrap','tortilla_'+form,'Tortilla, '+form.replace('_',' '),
                    'تورتيلا ذرة' if form=='corn' else 'تورتيلا قمح كامل' if form=='whole_wheat' else 'تورتيلا قمح',False)
    if re.search(r'chick ?peas',n) and (re.search(r'boiled|cooked|ready to eat',n) or brand(name) in ['Wadi Food','Rich Land','Aqua','Hafsa','Daria']):
        return kind('chickpeas_canned','canned_chickpeas_pack','Canned chickpeas, can weight','حمص معلب، وزن العبوة قبل التصفية',False)
    if 'red kidney beans' in n and not re.search(r'\+|bundle|dried',n):
        return kind('kidney_beans_canned','canned_kidney_beans_pack','Canned kidney beans, can weight','فاصوليا حمراء معلبة، وزن العبوة قبل التصفية',False)
    if 'sweet corn' in n and brand(name) in ['Rich Land','Hafsa','Wadi Food','Tolido','Daria','Spinneys'] and not re.search(r'pieces|pcs|sliced',n):
        return kind('sweet_corn_canned','canned_corn_pack','Canned corn, can weight','ذرة معلبة، وزن العبوة قبل التصفية',False)
    if 'tuna' in n and not re.search(r'smoked|hot|chili|liver|lemon|pepper',n):
        form='solid' if 'solid' in n else 'chunks' if 'chunks' in n else 'shredded' if 'shredded' in n else 'other'
        return kind('tuna_canned','tuna_'+form,'Tuna '+form+', can weight',
                    {'solid':'تونة قطعة واحدة','chunks':'تونة قطع','shredded':'تونة مفتتة','other':'تونة'}[form]+'، وزن العبوة قبل التصفية',False)
    for token,i,en,ar in [('paprika','paprika','Paprika','بابريكا'),('sumac','sumac','Sumac','سماق'),
        ('turmeric','turmeric','Turmeric','كركم'),('oregano','oregano_dried','Dried oregano','أوريجانو مجفف'),
        ('basil','basil_dried','Dried basil','ريحان مجفف')]:
        if token in n and brand(name) in ['Al Doha','Bab El Sham','Abu Auf','Rehana','Imtenan','Haj Arafa'] and not re.search(r'flavour|flavor|fresh|sauce|with|cheese|peanuts|pastry',n):
            if 'smoked' in n:
                return kind(i,i+'_smoked','Smoked '+en,ar+' مدخنة')
            return kind(i,i,en,ar)
    if re.search(r'cinnamon (powder|ground)|ground cinnamon',n):
        return kind('cinnamon_ground','cinnamon_ground','Ground cinnamon','قرفة مطحونة')
    if re.search(r'seven spices|7 spices',n):
        return kind('seven_spice','seven_spice','Seven spice blend, blends vary','خلطة السبع بهارات، الخلطات مختلفة',False)
    if re.search(r'zaatar mahawaj|thyme mix|syrian thyme',n):
        return kind('zaatar','zaatar_blend','Zaatar blend, blends vary','زعتر مخلوط، الخلطات مختلفة',False)
    if 'soy sauce' in n:
        variant='less_sodium' if 'less sodium' in n else 'dark' if 'dark' in n else 'light' if 'light' in n else 'standard'
        return kind('soy_sauce','soy_'+variant,'Soy sauce, '+variant.replace('_',' '),
                    'صوص صويا '+{'less_sodium':'قليل الصوديوم','dark':'غامق','light':'فاتح','standard':'عادي'}[variant],variant!='standard')
    if 'sesame oil' in n:
        cold='cold pressed' in n or 'extra virgin' in n
        return kind('sesame_oil','sesame_oil_cold' if cold else 'sesame_oil',
                    'Cold pressed sesame oil' if cold else 'Sesame oil, check processing',
                    'زيت سمسم معصور على البارد' if cold else 'زيت سمسم، راجع طريقة التصنيع',False)
    if re.search(r'mint (dry|dried)|dried mint',n):
        return kind('mint_dried','mint_dried','Dried mint','نعناع مجفف')
    if re.search(r'whole chicken',n) and not re.search(r'burger|breaded|grill|spice',n):
        return kind('chicken_whole','whole_chicken_variable','Whole chicken, size varies','دجاجة كاملة، الحجم متغير',False)
    if re.search(r'chicken (breast|fillet)|boneless chicken breasts',n) and not re.search(r'pane|strips|spic|breaded|grill|smok|cooked',n):
        return kind('chicken_breast','chicken_breast','Plain chicken breast','صدور دجاج سادة')
    if 'duck' in n and not re.search(r'spice|flavour|flavor',n):
        frozen='frozen' in n
        return kind('duck_whole','duck_frozen' if frozen else 'duck_fresh',
                    'Whole frozen duck, size varies' if frozen else 'Fresh duck',
                    'بطة كاملة مجمدة، الحجم متغير' if frozen else 'بط طازج',False)
    if 'rabbit' in n and not re.search(r'jelly|pencil|toy',n):
        return kind('rabbit_meat','rabbit_meat','Rabbit meat','لحم أرانب',False)
    if 'pigeon' in n:
        return kind('pigeon','pigeon','Pigeon','حمام',False)
    if re.search(r'beef cubes',n):
        fat='no_fat' if 'no fat' in n or 'low fat' in n else 'with_fat' if 'with fat' in n else 'standard'
        return kind('beef_cubes','beef_cubes_'+fat,'Beef cubes, '+fat.replace('_',' '),
                    'لحم مكعبات '+{'no_fat':'قليل الدهن','with_fat':'بالدهن','standard':'عادي'}[fat],False)
    if re.search(r'minced beef|beef mince',n):
        low='low fat' in n
        return kind('ground_beef','minced_beef_low' if low else 'minced_beef',
                    'Low fat minced beef' if low else 'Minced beef',
                    'لحم مفروم قليل الدهن' if low else 'لحم مفروم',False)
    if 'beef liver' in n:
        return kind('beef_liver','beef_liver','Beef liver','كبدة بقري')
    if re.search(r'basterma|basturma|pastrami',n) and not re.search(r'with|flavor|flavour|smoked|cheese|salad|sambousek|spring roll',n):
        return kind('basturma','basturma','Basturma','بسطرمة')
    if 'sausage' in n and not re.search(r'pie|flavor|flavour|hot dog|smoked|chicken|ostrich',n):
        return kind('sausage_sujuk','oriental_sausage','Oriental sausage, check blend','سجق شرقي، راجع الخلطة',False)
    if 'white fish' in n:
        return kind('white_fish','white_fish','White fish, check cut and form','سمك أبيض، راجع القطعة والنوع',False)
    if 'shrimp' in n and not re.search(r'breaded|pressed|cocktail|soup',n):
        variant='shell' if 'with shell' in n or 'unpeeled' in n else 'peeled' if 'peeled' in n else 'unspecified'
        return kind('shrimp','shrimp_'+variant,'Shrimp, '+variant.replace('_',' '),
                    'جمبري '+{'shell':'بالقشر','peeled':'مقشر','unspecified':'راجع التقشير والحجم'}[variant],False)
    if 'squid' in n:
        return kind('squid','squid','Squid','سبيط',False)
    if 'olive' in n and not re.search(r'oil|cheese|with|pizza|carrot',n):
        variant='kalamata' if 'kalamata' in n else 'green_sliced' if 'green' in n and 'slic' in n else 'green' if 'green' in n else 'black' if 'black' in n else 'other'
        return kind('olives','olives_'+variant,'Olives '+variant.replace('_',' ')+', pack weight',
                    'زيتون '+{'kalamata':'كالاماتا','green_sliced':'أخضر شرائح','green':'أخضر','black':'أسود','other':'نوع آخر'}[variant]+'، وزن العبوة',False)
    if re.search(r'juice|powder|paste|sauce|spice|flavour|flavor|pickl|stuffed|with |sliced cheese|tea|drink|biscuits|chocolate|cereal|pasta|soup|salted|vinegar|milk|cream|snack|protein|\bbar\b|syrup|spread|season|ketchup|peeled tomatoes|chopped tomatoes|canned|bread|lemonad|lemon grass|peanuts|w/',n):
        return None
    produce=[('onion','onion','Onion','بصل'),('garlic','garlic','Garlic','ثوم'),
      ('tomato','tomato','Tomatoes','طماطم'),('potato','potato','Potatoes','بطاطس'),
      ('carrot','carrot','Carrots','جزر'),('eggplant','eggplant','Eggplant','باذنجان'),
      ('zucchini','zucchini','Zucchini','كوسة'),('squash','zucchini','Zucchini','كوسة'),
      ('green beans','green_beans','Green beans','فاصوليا خضراء'),('white cabbage','cabbage','White cabbage','كرنب أبيض'),
      ('red cabbage','cabbage','Red cabbage','كرنب أحمر'),('grape leaves','grape_leaves','Grape leaves','ورق عنب'),
      ('parsley','parsley','Fresh parsley','بقدونس طازج'),('dill','dill','Fresh dill','شبت طازج'),
      ('coriander','coriander_fresh','Fresh coriander','كزبرة خضراء'),('lemon','lemon','Lemons','ليمون'),
      ('cucumber','cucumber','Cucumber','خيار'),('lettuce','lettuce','Lettuce','خس'),
      ('turnip','turnip','Turnip','لفت'),('spinach','spinach','Spinach','سبانخ'),
      ('green peas','green_peas','Green peas','بسلة'),('peas','green_peas','Green peas','بسلة'),
      ('taro','taro','Taro','قلقاس'),('colcasia','taro','Taro','قلقاس'),('colocasia','taro','Taro','قلقاس'),
      ('chard','swiss_chard','Chard','سلق'),('apple','apple','Apples','تفاح'),
      ('banana','banana','Bananas','موز'),('ginger','ginger_fresh','Fresh ginger','زنجبيل طازج'),
      ('mint','mint_fresh','Fresh mint','نعناع طازج'),('green pepper','green_pepper','Green pepper','فلفل أخضر')]
    for token,i,en,ar in produce:
        if token not in n: continue
        if i=='potato' and 'sweet potato' in n: return None
        if i=='onion' and ('green onion' in n or brand(name)=='Shaykhon'): return None
        if i=='cucumber' and brand(name) in ['Don Lopez','Dobella','Tiara']: return None
        if i=='green_pepper' and re.search(r'hot|jalapeno|chili',n): return None
        if i=='coriander_fresh' and not re.match(r'coriander\s*-',n): return None
        if i=='mint_fresh' and not re.match(r'(balady )?mint\s*-',n) and not n.startswith('green life'): return None
        if i=='green_peas' and re.search(r'chick|black eyed|with',n): return None
        if i in ['parsley','dill'] and not re.match(r'(green life )?(parsley|dill)\s*-',n): return None
        frozen='frozen' in n or brand(name) in ['Montana','Givrex','Basma','Shahrazad','Green House']
        organic='organic' in n
        variant='_cherry' if 'cherry' in n else '_red' if i in ['onion','apple','cabbage'] and 'red' in n else '_green' if i=='apple' and 'green' in n else ''
        minced=i=='garlic' and 'minced' in n
        prepared=re.search(r'prepared|stuffing|ready',n) is not None
        group=i+variant+('_frozen' if frozen else '_fresh')+('_organic' if organic else '')+('_minced' if minced else '_prepared' if prepared else '')
        return kind(i,group,('Organic ' if organic else '')+('Frozen ' if frozen else '')+en+(' (cherry)' if variant=='_cherry' else ' (red)' if variant=='_red' else ' (green)' if variant=='_green' else ''),
                    ar+(' مجمدة' if frozen else '')+(' عضوي' if organic else '')+(' شيري' if variant=='_cherry' else ' أحمر' if variant=='_red' else ' أخضر' if variant=='_green' else '')+(' مفروم' if minced else ' مجهز' if prepared else ''),not minced and not prepared)
    return None

def pack(row,page,group):
    n,display=row['name'],row['display']
    # A variable-weight price is per the displayed increment, not per the kg
    # sometimes mentioned in a title. Carrefour's 250g label likewise wins.
    if page['source']=='Spinneys Egypt':
        m=re.search(r'EGP\s*/\s*(\d+(?:\.\d+)?)\s*(Kg|Gm|g)\b',display,re.I)
        if m: return float(m[1])/(1000 if m[2].lower()!='kg' else 1),'kg','price_increment'
    else:
        m=re.search(r'EGP\s*[\d,.]+\s*\n(\d+(?:\.\d+)?)\s*(g|gm|kg)\b',display,re.I)
        if m:
            # Contradictory fixed packs are rejected, rather than resolved by fiat.
            amount=float(m[1])/(1000 if m[2].lower()!='kg' else 1)
            title=old_pack(n,'',group)
            if title[0] and (title[1]!='kg' or abs(title[0]-amount)>.00001):
                return None,None,'conflicting_pack_size'
            return amount,'kg','listing_price_increment'
    if re.search(r'\d+\s*[-/]\s*\d+\s*(?:g|gm|gram)',n,re.I):
        if re.search(r'1\s*(?:pc|piece)|whole chicken',n,re.I): return 1.,'piece','variable_weight_piece'
        return None,None,'weight_range'
    title=n.replace('Kilo','kg').replace('kilo','kg')
    q,u,b=old_pack(title,display,group)
    if q: return q,u,b
    m=re.search(r'(\d+)\s*(?:pc|pcs|pieces|piece)\b',n,re.I)
    if m: return float(m[1]),'piece','title_count'
    return None,None,'missing_pack_size'

products=[]
review=[]
unique={}
for page in extra['pages']:
    for row in page['rows']:
        if row.get('name'):
            unique[(page['source'],row.get('url'))]=(page,row)
for page,row in unique.values():
    classification=classify(row['name'])
    if not classification: continue
    i,g,rankable=classification
    available=any(not b['disabled'] for b in row['cartButtons'])
    match=re.search(r'EGP\s*([\d,]+(?:\.\d+)?)',row['display']) if page['source']=='Carrefour Egypt' else re.search(r'([\d,]+(?:\.\d+)?)\s*EGP',row['display'])
    q,u,basis=pack(row,page,g)
    if not available or not match or not q:
        review.append(dict(name=row['name'],url=row['url'],reason=basis if not q else 'price_or_stock_unconfirmed'))
        continue
    price=float(match[1].replace(',',''))
    products.append(dict(ingredient_id=i,comparison_group=g,brand=brand(row['name']),
        product=row['name'],pack_quantity=q,pack_unit=u,price_egp=price,
        unit_price_egp=round(price/q,4),price_type='promotion' if '%' in row['display'] else 'displayed_price_no_promotion_badge',
        promotion_expiry_display=next((line for line in row['display'].splitlines() if 'Ends in' in line),None),
        seller=page['source'],market_area=page['area'],checked_at_utc=page['checked_at_utc'],
        product_url=row['url'],source_page_url=page['page_url'],pack_evidence=basis,
        evidence='visible_live_browser_listing',rankable=rankable))

# Identical titles with different SKUs/prices are held until the product pages
# can explain the discrepancy. This applies across every collected search.
names={}
for p in products:
    names.setdefault((p['seller'],p['product'].lower()),[]).append(p)
bad={id(p) for rows in names.values() if len({p['price_egp'] for p in rows})>1 for p in rows}
for p in products:
    if id(p) in bad:
        review.append(dict(name=p['product'],url=p['product_url'],reason='same_title_different_price'))
products=[p for p in products if id(p) not in bad]
# A group must use one basis. Split mass and piece listings of the same type.
units={}
for p in products: units.setdefault(p['comparison_group'],set()).add(p['pack_unit'])
for p in products:
    g=p['comparison_group']
    if len(units[g])>1:
        suffix=p['pack_unit']; p['comparison_group']=g+'_'+suffix
        labels[p['comparison_group']]={k:v+(' (per piece)' if k=='en' and suffix=='piece' else ' (by weight)' if k=='en' else ' (بالقطعة)' if suffix=='piece' else ' (بالوزن)') for k,v in labels[g].items()}

combined={(p['ingredient_id'],p['seller'],p['market_area'],p['product_url']):p for p in original['products']}
for p in products: combined[(p['ingredient_id'],p['seller'],p['market_area'],p['product_url'])]=p
# Existing Egyptian pasta records also resolve the World Kitchens spaghetti id.
for p in list(combined.values()):
    if p['ingredient_id']=='pasta_macaroni' and p['comparison_group']=='pasta_spaghetti':
        copy={**p,'ingredient_id':'pasta_spaghetti'}
        combined[(copy['ingredient_id'],copy['seller'],copy['market_area'],copy['product_url'])]=copy
completion_file = HERE / 'completion_observations.json'
if completion_file.exists():
    for observed in json.loads(completion_file.read_text(encoding='utf8')):
        p={k:v for k,v in observed.items() if k not in ['visible_evidence','group_en','group_ar']}
        p['price_type']='displayed_price_no_promotion_badge'
        p['promotion_expiry_display']=None
        p['unit_price_egp']=round(p['price_egp']/p['pack_quantity'],4)
        labels[p['comparison_group']]={'en':observed['group_en'],'ar':observed['group_ar']}
        combined[(p['ingredient_id'],p['seller'],p['market_area'],p['product_url'])]=p
catalog['products']=sorted(combined.values(),key=lambda p:(p['ingredient_id'],p['comparison_group'],p['price_egp']/p['pack_quantity'],p['brand']))
catalog['group_labels']=labels
ASSET.write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
(HERE/'additional_prices.json').write_text(json.dumps(dict(products=products,needs_review=review),ensure_ascii=False,indent=2)+'\n',encoding='utf8')
ingredients=sum([json.loads((ROOT/path).read_text(encoding='utf8')) for path in ['seed/seed_data/ingredients.json','seed/world_seed_data/world_ingredients.json']],[])
counts=Counter(p['ingredient_id'] for p in catalog['products'])
coverage=[dict(ingredient_id=i['id'],name=i['name_en'],verified_observations=counts[i['id']],
    status='observed_listings' if counts[i['id']] else 'catalog_estimate_only',
    estimated_price_egp_per_100g=i.get('price_egp_per_100g')) for i in ingredients]
(HERE/'ingredient_coverage.json').write_text(json.dumps(coverage,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
print(json.dumps(dict(observations=len(catalog['products']),covered=sum(bool(counts[i['id']]) for i in ingredients),
    ingredients=len(ingredients),additional=len(products),needs_review=len(review),
    missing=[i['id'] for i in ingredients if not counts[i['id']]]),indent=2))
