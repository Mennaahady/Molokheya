"""Every word on a campaign post, Arabic and English, and the captions that go with them.

Copy lives apart from layout because it gets argued with far more often. A reviewer
who does not read Python should still be able to read this file. Named posts_copy
rather than copy because social/campaign sits first on sys.path and a module called
copy would shadow the standard library's.

Rules the file follows, enforced by rules.py:

- Before launch (day -7 to -1) a post asks for the waitlist and never mentions
  downloading. From day 0 it asks to download and never mentions the waitlist.
- No em dashes. "Free to start", never "free" on its own; the 90 day offer is "on us"
  in English. Arabic is Egyptian dialect, in the voice of landing/ar/index.html.
- `head` and `support` are drawn on the image, so no diacritics in them. `caption`
  and `tags` are text the platform sets itself.

Nothing numeric is typed. Placeholders are filled from the catalog by render_text:

    {d1}..{d6}   dish names, in post order, in the post's language
    {p1}..{p6}   their prices, "21 EGP" or "21 جنيه"
    {k1}..{k6}   their calories
    {total}      the price of all the post's dishes added up
    {count}      how many dishes the post shows
    {days}       "7 days" / "7 أيام", for the countdown
    {kcal}       the daily target of the default Molokheya card on the landing page

Recipe posts take their caption from captions.build, the same builder the recipe
carousels use, so they carry no `caption` here.
"""

import functools
import json
import os

import paths  # noqa: F401

import figures

WAITLIST_CALL = {
    "en": "Join the waitlist for 90 days of Molokheya+ on us. Link in bio.",
    "ar": "سجل في قائمة الانتظار وخد 90 يوم Molokheya+ مجانا. اللينك في البايو.",
}
DOWNLOAD_CALL = {
    "en": "Download Molokheya{on_stores}. Free to start. Link in bio.",
    "ar": "حمل ملوخية{on_stores}. ابدأ مجانا. اللينك في البايو.",
}
TAGS = {
    "en": "#Molokheya #EgyptianFood #HomeCooking #MealPlanning",
    "ar": "#ملوخية #أكل_مصري #اكل_بيتي #مطبخ_مصري",
}

# Words that may not appear before day 0 (store), or from day 0 on (waitlist).
STORE_WORDS = {
    "en": ["download", "app store", "google play", "play store", "open app", "out now", "available now"],
    "ar": ["تحميل", "حمّل", "حمل التطبيق", "حمل ملوخية", "نزل التطبيق", "نزّل", "افتح التطبيق",
           "متاح دلوقتي", "وصلت", "app store", "google play"],
}
WAITLIST_WORDS = {"en": ["waitlist"], "ar": ["قائمة الانتظار"]}
# The 90 days of Molokheya+ is a reward for joining the waitlist and for nothing else: no post from launch day on may mention it.
OFFER_WORDS = {"en": ["90 days", "90-day"], "ar": ["90 يوم"]}
INSTALL_CLAIMS = {
    "en": ["nothing to install", "no install", "no app to install", "nothing to download"],
    "ar": ["مفيش حاجة تنزلها", "من غير ما تنزل", "من غير تحميل"],
}


def _post(en, ar, tags=True):
    """en and ar are (head, support, caption) or (head, support) for a recipe post."""
    out = {}
    for lang, parts in (("en", en), ("ar", ar)):
        entry = {"head": parts[0], "support": parts[1], "tags": TAGS[lang] if tags else ""}
        if len(parts) > 2:
            entry["caption"] = parts[2]
        out[lang] = entry
    return out


W_EN, W_AR = WAITLIST_CALL["en"], WAITLIST_CALL["ar"]
D_EN, D_AR = DOWNLOAD_CALL["en"], DOWNLOAD_CALL["ar"]
TRIO = "{d1} {p1}. {d2} {p2}. {d3} {p3}."

COPY = {
    # ---- countdown -------------------------------------------------------------
    "cd-07": _post(
        ("Your week of meals,\nsorted.", "Molokheya is coming. {days} to go.",
         "A week to go. Real Egyptian recipes, planned day by day, with one shopping list and the cost of every plate. " + W_EN),
        ("أكل أسبوعك كله،\nمتظبط.", "ملوخية قربت. فاضل {days}.",
         "فاضل أسبوع. وصفات مصرية حقيقية، متخططة يوم بيوم، مع قايمة تسوق واحدة وتكلفة كل طبق. " + W_AR)),
    "cd-06": _post(
        ("What does a meal\ncost?", TRIO,
         "Every plate in Molokheya has a price per serving, in Egyptian pounds, before you shop: {d1} {p1}, {d2} {p2}, {d3} {p3}. " + W_EN),
        ("الأكل\nبكام؟", TRIO,
         "كل طبق في ملوخية ليه سعر للفرد بالجنيه قبل ما تروح السوق: {d1} {p1}، {d2} {p2}، {d3} {p3}. " + W_AR)),
    "cd-05": _post(
        ("Your week,\non one board.", "{count} meals, one total: {total}.",
         "Plan the week on one board and see the total in EGP before you shop. This one: {count} meals for {total}. " + W_EN),
        ("أسبوعك كله،\nعلى سبورة واحدة.", "{count} وجبات، وإجمالي واحد: {total}.",
         "خطط أسبوعك على سبورة واحدة وشوف الإجمالي بالجنيه قبل ما تشتري. دي {count} وجبات بـ {total}. " + W_AR)),
    "cd-04": _post(
        ("One shopping list,\nmade for you.", "Every ingredient from the week, added up.",
         "Pick your meals and Molokheya builds one shopping list, scaled to how many you are feeding. " + W_EN),
        ("قايمة تسوق واحدة،\nبتتكتب لوحدها.", "كل مكونات الأسبوع، متجمعة.",
         "اختار أكلاتك وملوخية بتعملك قايمة تسوق واحدة، والكميات متظبطة على عدد اللي هتأكلهم. " + W_AR)),
    "cd-03": _post(
        ("Your numbers,\nworked out.", "{kcal} kcal a day, from your age, weight and goal. A Molokheya+ feature.",
         "Set your profile once and Molokheya works out your daily calories and macros, then keeps every suggestion inside your allergies and preferences. That part is Molokheya+. An estimate for general information, not medical advice. " + W_EN),
        ("أرقامك،\nمحسوبة.", "{kcal} كالوري في اليوم، من سنك ووزنك وهدفك. ميزة في Molokheya+.",
         "اعمل ملفك مرة واحدة وملوخية بتحسب سعراتك وماكروزك كل يوم، وبتخلي كل اقتراح جوه حساسيتك وتفضيلاتك. الجزء ده في Molokheya+. تقدير للمعلومات العامة، مش نصيحة طبية. " + W_AR)),
    "cd-02": _post(
        ("The food you\ngrew up eating.", "{d1}, {d2}, {d3} and {d4}.",
         "Real Egyptian home recipes, in Arabic and English, with no shortcuts. " + W_EN),
        ("الأكل اللي\nاتربينا عليه.", "{d1} و{d2} و{d3} و{d4}.",
         "وصفات مصرية بيتي حقيقية، بالعربي والإنجليزي، من غير اختصارات. " + W_AR)),
    "cd-01": _post(
        ("Tomorrow.", "Last call for the waitlist: 90 days of Molokheya+ on us.",
         "Molokheya arrives tomorrow. Real Egyptian meals, one shopping list and the price of every plate. Last call: " + W_EN),
        ("بكرة.", "آخر فرصة في قائمة الانتظار: 90 يوم Molokheya+ مجانا.",
         "ملوخية بكرة. أكل مصري حقيقي، وقايمة تسوق واحدة، وسعر كل طبق. آخر فرصة: " + W_AR)),
    # ---- launch week -----------------------------------------------------------
    "launch-00": _post(
        ("It's here.", "Molokheya is {where}. Free to start.",
         "Molokheya is here. Plan your week of real Egyptian meals, with one shopping list and the cost of every plate. " + D_EN),
        ("وصلت.", "ملوخية {where}. ابدأ مجانا.",
         "ملوخية وصلت. خطط أسبوعك على أكل مصري حقيقي، مع قايمة تسوق واحدة وتكلفة كل طبق. " + D_AR)),
    "lw-01": _post(
        ("Three meals,\nthree prices.", TRIO,
         "Every plate has a price per serving: {d1} {p1}, {d2} {p2}, {d3} {p3}. " + D_EN),
        ("تلات أكلات،\nتلات أسعار.", TRIO,
         "كل طبق ليه سعر للفرد: {d1} {p1}، {d2} {p2}، {d3} {p3}. " + D_AR)),
    "lw-02": _post(
        ("{d1}", "{p1} a serving, {k1} kcal.",
         "{d1}: {p1} a serving and {k1} kcal, with the full recipe in the app. " + D_EN),
        ("{d1}", "{p1} للفرد، {k1} كالوري.",
         "{d1}: {p1} للفرد و{k1} كالوري، والوصفة كاملة في التطبيق. " + D_AR)),
    "lw-03": _post(
        ("Your week for\n{total}.", "{count} real Egyptian meals, planned.",
         "{count} meals, one board, {total} for the week. Plan yours in the app. " + D_EN),
        ("أسبوعك بـ\n{total}.", "{count} وجبات مصرية حقيقية، متخططة.",
         "{count} وجبات، سبورة واحدة، و{total} للأسبوع. اعمل أسبوعك في التطبيق. " + D_AR)),
    "lw-04": _post(
        ("Plan. List. Shop.", "Three steps from \"what to eat\" to one list.",
         "Pick your meals, get one shopping list, see the cost before you shop. " + D_EN),
        ("خطط. قايمة. اشتري.", "3 خطوات من \"نطبخ إيه\" لقايمة واحدة.",
         "اختار أكلاتك، وخد قايمة تسوق واحدة، وشوف التكلفة قبل ما تشتري. " + D_AR)),
    "lw-05": _post(
        ("Free to start.\nMolokheya+ is optional.", "Plan your week, get your list and see every price. Add calories and macros with Molokheya+.",
         "Everything you need to plan the week is free to start. Molokheya+ is the optional upgrade for calorie and macro targets, allergy filters and a plan that adapts to you. " + D_EN),
        ("ابدأ مجانا.\nوالاشتراك اختياري.", "خطط أسبوعك، وخد قايمة تسوقك، وشوف كل سعر. وزود السعرات والماكروز مع Molokheya+.",
         "كل اللي تحتاجه عشان تخطط أسبوعك تبدأ بيه مجانا. و Molokheya+ هو الاشتراك الاختياري للسعرات والماكروز وفلترة الحساسية وخطة بتتظبط عليك. " + D_AR)),
    "lw-06": _post(
        ("Thank you for\nyour first week.", "Tell us what you cooked.",
         "A week of real Egyptian meals. Thank you for planning with us. Tell us what you cooked. " + D_EN),
        ("شكرا على\nأول أسبوع.", "قولنا طبخت إيه.",
         "أسبوع من الأكل المصري الحقيقي. شكرا إنك خططت معانا. قولنا طبخت إيه. " + D_AR)),
}

# ---- weeks 2 to 4: a recipe, a price post and a board each week ---------------
for _week in (2, 3, 4):
    COPY["w%d-1" % _week] = _post(
        ("Recipe of the week", "{d1}: ingredients, nutrition and cost per serving."),
        ("وصفة الأسبوع", "{d1}: المكونات والتغذية وسعر الفرد."), tags=False)

COPY["w2-2"] = _post(
    ("What's on the table?\n{p1}, {p2} or {p3}.", "{d1}, {d2} or {d3}.",
     "What's on the table? {d1} is {p1}, {d2} is {p2}, {d3} is {p3} a serving. " + D_EN),
    ("نطبخ إيه؟\n{p1} ولا {p2} ولا {p3}.", "{d1} ولا {d2} ولا {d3}.",
     "نطبخ إيه؟ {d1} بـ {p1}، {d2} بـ {p2}، {d3} بـ {p3} للفرد. " + D_AR))
COPY["w3-2"] = _post(
    ("Meals by budget.", TRIO,
     "Pick a meal by budget: {d1} {p1}, {d2} {p2}, {d3} {p3} a serving. " + D_EN),
    ("الأكل على قد\nالميزانية.", TRIO,
     "اختار أكلك على قد ميزانيتك: {d1} {p1}، {d2} {p2}، {d3} {p3} للفرد. " + D_AR))
COPY["w4-2"] = _post(
    ("The price is on\nevery plate.", TRIO,
     "Every plate shows its price per serving. {d1} {p1}, {d2} {p2}, {d3} {p3}. " + D_EN),
    ("السعر مكتوب\nعلى كل طبق.", TRIO,
     "كل طبق سعره مكتوب للفرد. {d1} {p1}، {d2} {p2}، {d3} {p3}. " + D_AR))
COPY["w2-3"] = _post(
    ("Plan your weekend.", "{count} meals, {total} in all.",
     "Plan the weekend on one board: {count} meals, {total} in all. " + D_EN),
    ("خطط ويك إندك.", "{count} وجبات، إجماليها {total}.",
     "خطط ويك إندك على سبورة واحدة: {count} وجبات، إجماليها {total}. " + D_AR))
COPY["w3-3"] = _post(
    ("Next week's\nmeals.", "{count} meals, {total} in all.",
     "Next week on one board: {count} meals, {total} in all. " + D_EN),
    ("أكل الأسبوع\nالجاي.", "{count} وجبات، إجماليها {total}.",
     "الأسبوع الجاي على سبورة واحدة: {count} وجبات، إجماليها {total}. " + D_AR))
COPY["w4-3"] = _post(
    ("Meals for the\nwhole week.", "{count} meals, {total} in all.",
     "The whole week on one board: {count} meals, {total} in all. " + D_EN),
    ("أكل الأسبوع\nكله.", "{count} وجبات، إجماليها {total}.",
     "الأسبوع كله على سبورة واحدة: {count} وجبات، إجماليها {total}. " + D_AR))

# The hero posts (a dish of the week) and the four-plate collages added in weeks 2 to 4.
_HERO = (("Dish of\nthe week.", "On the table\nthis week.", "One plate,\none price."),
         ("طبق الأسبوع.", "على السفرة\nالأسبوع ده.", "طبق واحد،\nوسعر واحد."))
_COLLAGE = (("Four plates\nto try.", "What to cook\nnext.", "Pick a plate."),
            ("أربع أكلات\nتجربهم.", "نطبخ إيه\nبعد كده؟", "اختار طبقك."))
for _i, _n in enumerate((2, 3, 4)):
    COPY["w%d-4" % _n] = _post(
        (_HERO[0][_i], "{d1}: {p1} a serving, {k1} kcal.",
         "Dish of the week: {d1}. {p1} a serving and {k1} kcal, with the full recipe in the app. " + D_EN),
        (_HERO[1][_i], "{d1}: {p1} للفرد، {k1} كالوري.",
         "طبق الأسبوع: {d1}. {p1} للفرد و{k1} كالوري، والوصفة كاملة في التطبيق. " + D_AR))
    COPY["w%d-5" % _n] = _post(
        (_COLLAGE[0][_i], "{d1}, {d2}, {d3} and {d4}.",
         "Four plates to try this week: {d1}, {d2}, {d3} and {d4}. Each one has its price per serving in the app. " + D_EN),
        (_COLLAGE[1][_i], "{d1} و{d2} و{d3} و{d4}.",
         "أربع أكلات تجربها الأسبوع ده: {d1} و{d2} و{d3} و{d4}. وكل واحدة سعرها للفرد في التطبيق. " + D_AR))

# The two 1.1 teasers. Wording is the English and Arabic Menna approved. "Coming soon", never a version or a date.
SOON_WORDS = {"en": ["coming soon"], "ar": ["قريبا"]}
VERSION_WORDS = {"en": ["1.1", "version", "update", "release", "next month", "next week"],
                 "ar": ["الاصدار", "الإصدار", "تحديث", "الشهر الجاي"]}
# Features that are not built or not live: no post may mention them at all.
NOT_LIVE_WORDS = {"en": ["assistant", "ask molokheya", "camera", "photo", "picture", "snap"],
                  "ar": ["المساعد", "اسأل ملوخية", "كاميرا", "صورة", "صور طبق"]}
# ...except in the one "coming soon" post about that very feature (Menna asked for both teased).
ALLOWED_NOT_LIVE = {"t-bot": {"assistant", "ask molokheya", "المساعد", "اسأل ملوخية"},
                    "t-photo": {"camera", "photo", "picture", "snap", "كاميرا", "صورة", "صور طبق"}}
# No post, teaser or not, may say calories are counted from a picture: the camera finds the dish in our catalog and
# shows the calories we computed for it, and a camera cannot count the oil in a koshari.
NEVER_WORDS = {"en": ["calories from a photo", "calories from photos", "from a photo", "from photos", "count calories",
                      "counts calories", "counting calories", "count the calories"],
               "ar": ["من صورة", "من الصور", "بنعد السعرات", "بيعد السعرات", "تعد السعرات", "يعد السعرات"]}
COPY["t-world"] = _post(
    ("World Kitchens,\ncoming soon.",
     "40 easy dishes from Italy, Mexico, Asia and Lebanon, with ingredients from any shop in Egypt.",
     "World Kitchens is coming soon. 40 easy dishes from Italy, Mexico, Asia and Lebanon, with ingredients from any shop in Egypt. " + D_EN),
    ("أكل أجنبي،\nقريبا.",
     "40 أكلة إيطالية ومكسيكية وآسيوية ولبنانية، سهلة ومكوناتها موجودة في أي محل في مصر.",
     "أكل أجنبي قريبا. 40 أكلة إيطالية ومكسيكية وآسيوية ولبنانية، سهلة ومكوناتها موجودة في أي محل في مصر. " + D_AR))
COPY["t-log"] = _post(
    ("Log what\nyou ate.",
     "With Molokheya+, log what you ate and see your day's calories against your target.",
     "Coming soon with Molokheya+: log what you ate and see your day's calories against your target. " + D_EN),
    ("سجل\nأكلت إيه.",
     "مع Molokheya+ سجل أكلت إيه وشوف سعراتك النهارده قدام هدفك.",
     "قريبا. مع ملوخية+ سجّل أكلت إيه وشوف سعراتك النهارده قدّام هدفك. " + D_AR))
COPY["t-bot"] = _post(
    ("Ask Molokheya,\ncoming soon.",
     "Ask where something is or how to do it, in Arabic or English. With Molokheya+, ask about your own plan and calories.",
     "Ask Molokheya is coming soon. Ask where something is or how to do it, in Arabic or English. With Molokheya+, ask about your own plan and calories. " + D_EN),
    ("اسأل ملوخية،\nقريبا.",
     "اسأل فين الحاجة أو إزاي تعملها، بالعربي أو بالإنجليزي. ومع Molokheya+ اسأل عن خطتك وسعراتك.",
     "اسأل ملوخية قريبا. اسأل فين الحاجة أو إزاي تعملها، بالعربي أو بالإنجليزي. ومع Molokheya+ اسأل عن خطتك وسعراتك. " + D_AR))
COPY["t-photo"] = _post(
    ("Snap your plate,\ncoming soon.",
     "We find the dish in our own catalog, you confirm the portion, and you see the calories we have for it.",
     "Coming soon with Molokheya+: photograph your plate. We find the dish in our own catalog, you confirm the portion, and you see the calories we have for it. " + D_EN),
    ("صور طبقك،\nقريبا.",
     "بنعرف الطبق من قايمتنا، وإنت تأكد الحصة، وتشوف السعرات اللي عندنا له.",
     "قريبا مع Molokheya+: صور طبقك. بنعرف الطبق من قايمتنا، وإنت تأكد الحصة، وتشوف السعرات اللي عندنا له. " + D_AR))
# What a teaser draws besides its words: a big figure (or none) and a row of chips.
TEASER_STAT = {"t-world": "40", "t-log": "", "t-bot": "Ask", "t-photo": ""}
TEASER_CHIPS = {
    "t-world": {"en": ["Italy", "Mexico", "Asia", "Lebanon"], "ar": ["إيطاليا", "المكسيك", "آسيا", "لبنان"]},
    "t-log": {"en": [], "ar": []},   # the board already says Molokheya+
    "t-bot": {"en": ["Where is it?", "How do I?"], "ar": ["فين؟", "إزاي؟"]},
    "t-photo": {"en": [], "ar": []},
}


# Strings drawn on posts that are not part of any one post's copy: footers, the sticker
# tags, the example shopping list, the three steps, store badge labels. rules.check_shared
# holds them to the same rules as COPY. No diacritics anywhere, as everything here is drawn.
SHARED = {
    "footer_countdown": {"en": "Join the waitlist. Link in bio.", "ar": "سجل في قائمة الانتظار. اللينك في البايو."},
    "footer_free": {"en": "Free to start.", "ar": "ابدأ مجانا."},
    "soon": {"en": "Coming soon", "ar": "قريبا"},
    "example": {"en": "example", "ar": "مثال"},
    "recipe_cta": {"en": "The full method is in the app", "ar": "الطريقة كاملة في التطبيق"},
    "badges": {"en": {"app_store": "Download on the App Store", "play": "Get it on Google Play"},
               "ar": {"app_store": "حمل من App Store", "play": "حمل من Google Play"}},
    # The six window stickers on the countdown's opening post. {p1} is the sticker's own dish.
    "stickers": {
        "en": [("{p1}", "per serving"), ("Plan all 7 days", "meal planner"), ("One shopping list", "made for you"),
               ("عربي + English", "right to left too"), ("Free to start", "upgrade is optional"),
               ("+ Calories and macros", "Molokheya+")],
        "ar": [("{p1}", "للطبق"), ("خطط الأسبوع كله", "مخطط الوجبات"), ("قايمة تسوق واحدة", "بتتكتب لوحدها"),
               ("عربي وإنجليزي", "غير اللغة في أي وقت"), ("ابدأ مجانا", "والاشتراك اختياري"),
               ("+ سعرات وماكروز", "Molokheya+")],
    },
    "list_title": {"en": "Shopping list", "ar": "قايمة التسوق"},
    "list_lines": {
        "en": [("Rice", "1 kg"), ("Brown lentils", "500 g"), ("Onions", "1 kg"), ("Tomatoes", "2 kg")],
        "ar": [("رز", "1 كجم"), ("عدس بني", "500 جم"), ("بصل", "1 كجم"), ("طماطم", "2 كجم")],
    },
    "steps": {
        "en": [("Plan", "Pick your meals", "Drop real Egyptian recipes into your week."),
               ("List", "Get one shopping list", "Every ingredient, added up."),
               ("Shop", "Know the cost first", "The price per serving, before you spend.")],
        "ar": [("خطط", "اختار أكلك", "حط وصفات مصرية حقيقية في أسبوعك."),
               ("قايمة", "خد قايمة تسوق واحدة", "كل المكونات، متجمعة."),
               ("اشتري", "اعرف التكلفة الأول", "سعر الطبق، قبل ما تصرف.")],
    },
}
# Which `ticket` posts show the shopping list and which show the three steps.
TICKET_VARIANT = {"cd-04": "list", "lw-04": "steps"}


def sticker_text(lang, index, dish):
    tag, sub = SHARED["stickers"][lang][index]
    return tag.format(p1=figures.price(lang, dish.cost)), sub


class _Strict(dict):
    def __missing__(self, key):
        raise KeyError("unknown placeholder {%s}" % key)


@functools.lru_cache(maxsize=1)
def _landing_defaults():
    """The default Molokheya card, computed by landing/calc.js through Node, as the page does."""
    import build_pages
    return build_pages.load_defaults()


def days_phrase(lang, post):
    n = -post.offset if post.offset < 0 else 0
    if lang == "en":
        return "%d %s" % (n, "day" if n == 1 else "days")
    return "يوم واحد" if n == 1 else "يومين" if n == 2 else "%d أيام" % n


STORES_JSON = os.path.join(paths.ROOT, "tools", "landing_page", "stores.json")
STORE_NAMES = {"en": {"app_store": "the App Store", "play": "Google Play", "both": "the App Store and Google Play"},
               "ar": {"app_store": "App Store", "play": "Google Play", "both": "App Store و Google Play"}}


def load_stores():
    with open(STORES_JSON, encoding="utf-8") as f:
        return json.load(f)


def stores_phrase(lang, stores=None):
    """The stores a download line may name: only those with a URL in stores.json. Empty when none."""
    stores = load_stores() if stores is None else stores
    have = [key for key in ("app_store", "play") if stores.get(key)]
    names = STORE_NAMES[lang]
    return names["both"] if len(have) == 2 else names[have[0]] if have else ""


def store_words(lang, stores=None):
    """The three fillings copy uses for the stores. With none set, no store is named at all."""
    names = stores_phrase(lang, stores)
    if lang == "ar":
        return {"stores": names, "on_stores": " من " + names if names else "", "where": "على " + names if names else "جاهزة"}
    return {"stores": names, "on_stores": " on " + names if names else "", "where": "on " + names if names else "here"}


def call_text(post, lang, stores=None):
    """The closing ask of a post's caption, with the stores filled in."""
    calls = WAITLIST_CALL if post.phase == "countdown" else DOWNLOAD_CALL
    return calls[lang].format(**store_words(lang, stores))


RECIPE_HOOK = {"en": "Recipe of the week: {name}.", "ar": "وصفة الأسبوع: {name}."}
# The card builder's own category tags (#DinnerIdeas, #غدا) would call every main dish dinner or lunch.
DROPPED_RECIPE_TAGS = {"#DinnerIdeas", "#غدا"}


def recipe_caption(post, lang, stores=None):
    """(body, tags) for a recipe post: the campaign's hook, the dish's own description and numbers from
    social/captions.py, then this campaign's ask. The card builder's own hook and call to action are not used,
    because its hooks say "Dinner tonight" and its call to action is not the campaign's."""
    import captions
    import render_cards
    meals, _ = render_cards.load()
    meal = next(m for m in meals if m["id"] == post.dishes[0])
    f = captions.facts(meal)
    f["name"] = meal["name_ar"] if lang == "ar" else meal["name_en"]
    description = meal["description_ar"] if lang == "ar" else meal["description_en"]
    stats = "\n".join(line.format(**f) for line in captions.STATS[lang])
    body = "\n\n".join([RECIPE_HOOK[lang].format(name=f["name"]), description, stats, call_text(post, lang, stores)])
    tags = " ".join(t for t in captions.hashtags(meal, lang) if t not in DROPPED_RECIPE_TAGS)
    return body, tags


def context(post, lang, dishes, stores=None):
    shown = [dishes[i] for i in post.dishes]
    ctx = _Strict(count=len(shown), total=figures.price(lang, figures.week_total(shown)),
                  days=days_phrase(lang, post), **store_words(lang, stores))
    for i, d in enumerate(shown, 1):
        ctx["d%d" % i] = d.ar if lang == "ar" else d.en
        ctx["p%d" % i] = figures.price(lang, d.cost)
        ctx["k%d" % i] = d.kcal
    return ctx


def render_text(post, lang, field, dishes, copy=None, stores=None):
    """One field of a post's copy with every placeholder filled from the catalog."""
    raw = (copy or COPY)[post.id][lang][field]
    ctx = context(post, lang, dishes, stores=stores)
    if "{kcal}" in raw:
        ctx["kcal"] = "{:,}".format(round(_landing_defaults()["target"]["final"]))
    return raw.format_map(ctx)
