"""Copy for the landing pages, English and Arabic.

Every visible string on the page lives here or in landing/planner-text-<lang>.js.
The head values (title, descriptions, social cards) are the live pages' own,
unchanged: the URLs and search snippets must not move on launch day. The first
paint is rendered from these tables; planner-text-*.js says the same things at
runtime, and test_pages.py fails if the two disagree.

House rules: no em dashes, "free to start" never "free", EGP in English and
جنيه in Arabic, Western digits, Arabic never letter-spaced. The profile card's
Arabic follows app/lib/l10n/app_ar.arb; the rest keeps the site's Egyptian
dialect voice.
"""

TEXT = {
    "en": {
        # head
        "title": "Molokheya: Real Egyptian meal planning, on your phone",
        "description": "Plan your week with real Egyptian recipes. Weekly meal plans, automatic shopping lists, nutrition and cost estimates. Free to start and bilingual.",
        "og_site_name": "Molokheya",
        "og_locale": "en_US",
        "og_locale_alt": "ar_EG",
        "og_description": "Real Egyptian recipes, weekly plans, and a shopping list that builds itself. Free to start, in Arabic and English.",
        "image_alt": "Molokheya: real Egyptian meal planning",
        "tw_title": "Molokheya: Real Egyptian meal planning, on your phone",
        "tw_description": "Real Egyptian recipes, weekly plans, and a shopping list that builds itself. Free to start. عربي &amp; English.",
        # nav and hero
        "logo_text": "Molokheya",
        "nav_features": "Features",
        "nav_how": "How it works",
        "nav_lang_code": "ar",
        "nav_lang_label": "عربي",
        "sign_html": '<span class="big latin">Molokheya</span>\n      <span class="small arabic" lang="ar">ملوخية</span>',
        "h1_html": "Your week of dinner, <mark>sorted.</mark>",
        "lede": "Real Egyptian recipes, planned day by day, with one shopping list and the cost of every plate. In Arabic and English.",
        "free_line_html": 'Free to start. Arabic and English. <span class="ltr">Molokheya+</span> is the optional upgrade.',
        "ticker_aria": "What Molokheya does",
        # profile
        "profile_eyebrow": "Your profile",
        "profile_h2": "Tell it about you. Get your numbers.",
        "profile_p": "Set your profile once. Molokheya works out your daily calories and macros, then keeps every suggestion inside your allergies and preferences. Try it here, it runs the same formula as the app.",
        "card_title": "Your Molokheya card",
        "card_example": "example",
        "legend_sex": "Sex",
        "legend_sex_note": "used only for the calorie formula",
        "sex_f": "Female",
        "sex_m": "Male",
        "lbl_age": "Age",
        "lbl_height": "Height (cm)",
        "lbl_weight": "Weight (kg)",
        "lbl_activity": "How active are you?",
        "act_sedentary": "Little or no exercise, desk job",
        "act_light": "Light exercise 1 to 3 days a week",
        "act_moderate": "Moderate exercise 3 to 5 days a week",
        "act_very": "Hard exercise 6 to 7 days a week",
        "act_extreme": "Very hard training or a physical job",
        "legend_goal": "Your goal",
        "goal_lose": "Lose gradually",
        "goal_keep": "Maintain",
        "goal_gain": "Gain gradually",
        "result_intro": "Your daily target, worked out from your card",
        "unit_kcal": "kcal",
        "calc_rest": "Resting calories",
        "calc_act": "With your activity",
        "calc_adj": "Goal adjustment",
        "calc_final": "Daily target",
        "mac_protein": "Protein",
        "mac_carbs": "Carbs",
        "mac_fat": "Fat",
        "disclaimer": "An estimate for general information, not medical advice. You can always set your own targets in the app.",
        "pref_allergy_h3": "Allergies and intolerances",
        "pref_allergy_p": "Dishes that contain them are ruled out in the planner below.",
        "pref_diet_h3": "How you eat",
        "pref_diet_p": "The app has 13 preferences. Here are four.",
        # board
        "board_eyebrow": "Try it here",
        "board_h2": "Build a week. Watch the total.",
        "board_p": "Tap a dish to put it on this week's board. The prices are the real cost per serving from the Molokheya catalog.",
        "board_title": "This week's board",
        "total_label": "Total for the week",
        "currency": "EGP",
        "tray_p": "Tap to add or remove. Up to seven dinners.",
        "tray_aria": "Dishes",
        # how, app
        "how_eyebrow": "How it works",
        "how_h2": 'From "what\'s for dinner" to one shopping list.',
        "app_eyebrow": "The app",
        "app_h2": "On your phone, in Arabic or English.",
        "app_p": "Three screens from the app.",
        # plus
        "plus_h2": "A nutrition plan built around you.",
        "plus_p_html": 'The optional upgrade. Everything on this page is free to start, and <span class="ltr">Molokheya+</span> adds the personal side.',
        "plus_li1": "Calorie and macro targets from your age, weight and goal",
        "plus_li2": "A weekly plan generated for you that adapts when targets change",
        "plus_li3": "Allergy and dietary filters, set once",
        "plus_li4": "Swap any meal you do not want with one tap",
        # close and footer
        "close_h2": "Dinner has a price. Now you know it.",
        "close_tagline_html": '<p class="ar" lang="ar" dir="rtl">اعرف تكلفة الغداء قبل ما تنزل السوق</p>',
        "foot_recipes": "Recipes",
        "foot_privacy": "Privacy",
        "foot_terms": "Terms",
        "foot_delete": "Delete account",
        "foot_support": "Support",
        "copied": "Copied ",
    },
    "ar": {
        "title": "ملوخية: تخطيط أكل مصري لأسبوعك، من موبايلك",
        "description": "وصفات مصرية حقيقية، خطة أكل أسبوعية، وقائمة تسوق بتتعمل لوحدها. اعرف كل طبق بيكلف كام. ابدأ مجانا، بالعربي والإنجليزي.",
        "og_site_name": "ملوخية",
        "og_locale": "ar_EG",
        "og_locale_alt": "en_US",
        "og_description": "وصفات مصرية حقيقية، خطة أكل أسبوعية، وقائمة تسوق بتتعمل لوحدها. اعرف كل طبق بيكلف كام. ابدأ مجانا.",
        "image_alt": "ملوخية: تخطيط أكل مصري حقيقي",
        "tw_title": "ملوخية: تخطيط أكل مصري لأسبوعك",
        "tw_description": "وصفات مصرية حقيقية، خطة أسبوعية، وقائمة تسوق بتتعمل لوحدها. ابدأ مجانا.",
        "logo_text": "ملوخية",
        "nav_features": "المميزات",
        "nav_how": "إزاي تبدأ",
        "nav_lang_code": "en",
        "nav_lang_label": "English",
        "sign_html": '<span class="big arabic">ملوخية</span>\n      <span class="small latin" lang="en" dir="ltr">Molokheya</span>',
        "h1_html": "أكل أسبوعك كله، <mark>متظبط.</mark>",
        "lede": "وصفات مصرية حقيقية، متخططة يوم بيوم، مع قائمة تسوق واحدة وتكلفة كل طبق. بالعربي والإنجليزي.",
        "free_line_html": 'ابدأ مجانا. عربي وإنجليزي. <span class="ltr">Molokheya+</span> هو الاشتراك الاختياري.',
        "ticker_aria": "ملوخية بتعمل إيه",
        "profile_eyebrow": "ملفك الشخصي",
        "profile_h2": "قولنا عنك. خد أرقامك.",
        "profile_p": "اعمل ملفك مرة واحدة. ملوخية بتحسب سعراتك وماكروزك كل يوم، وبتخلي كل اقتراح جوه حساسيتك وتفضيلاتك. جرّبها هنا، بنفس معادلة التطبيق.",
        "card_title": "كارت ملوخية بتاعك",
        "card_example": "مثال",
        "legend_sex": "النوع",
        "legend_sex_note": "بنستخدمه في معادلة السعرات بس",
        "sex_f": "أنثى",
        "sex_m": "ذكر",
        "lbl_age": "السن",
        "lbl_height": "الطول (سم)",
        "lbl_weight": "الوزن (كجم)",
        "lbl_activity": "مستوى النشاط",
        "act_sedentary": "قليل الحركة: حركة قليلة أو معدومة، شغل مكتبي",
        "act_light": "نشاط خفيف: تمرين خفيف من 1 لـ3 أيام في الأسبوع",
        "act_moderate": "نشاط متوسط: تمرين متوسط من 3 لـ5 أيام في الأسبوع",
        "act_very": "نشاط عالي: تمرين شاق من 6 لـ7 أيام في الأسبوع",
        "act_extreme": "نشاط مكثف جدًا: تدريب مكثف جدًا أو شغل مجهود بدني",
        "legend_goal": "هدفك",
        "goal_lose": "خسارة وزن تدريجية",
        "goal_keep": "الحفاظ على الوزن",
        "goal_gain": "زيادة وزن تدريجية",
        "result_intro": "هدفك اليومي، متحسوب من كارتك",
        "unit_kcal": "كالوري",
        "calc_rest": "احتياج السعرات وقت الراحة",
        "calc_act": "التقدير بعد تعديل النشاط",
        "calc_adj": "تعديل الهدف",
        "calc_final": "السعرات اليومية",
        "mac_protein": "البروتين",
        "mac_carbs": "الكربوهيدرات",
        "mac_fat": "الدهون",
        "disclaimer": "تقدير للمعلومات العامة، مش نصيحة طبية. تقدر تحط أهدافك بنفسك في التطبيق.",
        "pref_allergy_h3": "الحساسية وعدم التحمل",
        "pref_allergy_p": "الأكلات اللي فيها الحاجات دي بتتشال من الخطة تحت.",
        "pref_diet_h3": "طريقة أكلك",
        "pref_diet_p": "التطبيق فيه 13 تفضيل. هنا أربعة.",
        "board_eyebrow": "جرّبها هنا",
        "board_h2": "اعمل أسبوعك. وشوف الإجمالي.",
        "board_p": "اضغط على أي أكلة تحطها على سبورة الأسبوع. الأسعار هي تكلفة الطبق الحقيقية من وصفات ملوخية.",
        "board_title": "سبورة الأسبوع",
        "total_label": "إجمالي الأسبوع",
        "currency": "جنيه",
        "tray_p": "اضغط تضيف أو تشيل. لحد سبع وجبات.",
        "tray_aria": "الأكلات",
        "how_eyebrow": "إزاي تبدأ",
        "how_h2": 'من "نطبخ إيه؟" لقائمة تسوق واحدة.',
        "app_eyebrow": "التطبيق",
        "app_h2": "على موبايلك، بالعربي أو بالإنجليزي.",
        "app_p": "ثلاث شاشات من التطبيق.",
        "plus_h2": "خطة تغذية على مقاسك.",
        "plus_p_html": 'الاشتراك الاختياري. كل اللي في الصفحة دي مجاني للبدء، و<span class="ltr">Molokheya+</span> بيضيف الجانب الشخصي.',
        "plus_li1": "سعرات وماكروز من سنك ووزنك وهدفك",
        "plus_li2": "خطة أسبوعية بتتعمل لوحدها وبتتظبط لما أهدافك تتغير",
        "plus_li3": "فلترة الحساسية والقيود الغذائية، تظبطها مرة واحدة",
        "plus_li4": "بدّل أي وجبة مش عايزها بضغطة",
        "close_h2": "الغدا له سعر. وإنت دلوقتي عارفه.",
        "close_tagline_html": '<p class="ar" lang="en" dir="ltr">Know what dinner costs before you shop</p>',
        "foot_recipes": "وصفات",
        "foot_privacy": "الخصوصية",
        "foot_terms": "الشروط",
        "foot_delete": "حذف الحساب",
        "foot_support": "الدعم",
        "copied": "اتنسخ ",
    },
}

# These must equal the `dishes`, `days`, `allergies`, `diets`, `kcal` and `g` in landing/planner-text-<lang>.js.
DISH_NAMES = {
    "en": {"koshari": "Koshari", "ful_medames": "Ful Medames", "taameya": "Ta'meya", "om_ali": "Om Ali",
           "mahshi_wara2_enab": "Grape Leaves", "molokhia_chicken": "Molokhia + Chicken", "hawawshi": "Hawawshi",
           "bamia_lahma": "Okra & Beef", "fattah": "Fattah", "kofta_meshwiya": "Grilled Kofta", "basbousa": "Basbousa"},
    "ar": {"koshari": "كشري", "ful_medames": "فول مدمس", "taameya": "طعمية", "om_ali": "أم علي",
           "mahshi_wara2_enab": "محشي ورق عنب", "molokhia_chicken": "ملوخية بالفراخ", "hawawshi": "حواوشي",
           "bamia_lahma": "بامية باللحمة", "fattah": "فتة", "kofta_meshwiya": "كفتة مشوية", "basbousa": "بسبوسة"},
}
DAYS = {
    "en": ["Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri"],
    "ar": ["السبت", "الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة"],
}
ALLERGY_LABELS = {
    "en": {"lactose": "Lactose", "milk": "Milk", "gluten": "Gluten", "wheat": "Wheat", "egg": "Egg",
           "peanuts": "Peanuts", "tree_nuts": "Tree nuts", "sesame": "Sesame", "soy": "Soy", "fish": "Fish",
           "shellfish": "Shellfish"},
    "ar": {"lactose": "عدم تحمل اللاكتوز", "milk": "حساسية الحليب", "gluten": "تجنب الجلوتين",
           "wheat": "حساسية القمح", "egg": "حساسية البيض", "peanuts": "حساسية الفول السوداني",
           "tree_nuts": "حساسية المكسرات", "sesame": "حساسية السمسم", "soy": "حساسية الصويا",
           "fish": "حساسية السمك", "shellfish": "حساسية المحار"},
}
DIET_LABELS = {
    "en": {"vegetarian": "Vegetarian", "vegan": "Vegan", "no_red": "No red meat", "no_poultry": "No poultry"},
    "ar": {"vegetarian": "نباتي", "vegan": "نباتي صرف", "no_red": "بدون لحوم حمراء", "no_poultry": "بدون دواجن"},
}
UNITS = {"en": {"kcal": "kcal", "g": "g"}, "ar": {"kcal": "كالوري", "g": "جم"}}


def count(lang, n):
    if lang == "en":
        return "%d %s" % (n, "dinner" if n == 1 else "dinners")
    if n == 1:
        return "وجبة واحدة"
    if n == 2:
        return "وجبتين"
    return "%d %s" % (n, "وجبات" if n <= 10 else "وجبة")


def avg_line(lang, x):
    return "Average %s EGP per dinner" % x if lang == "en" else "المتوسط %s جنيه للوجبة" % x


def fit_line(lang, dinner, avg):
    if lang == "en":
        return ("Your dinner share is about %s kcal (30%% of your day). "
                "This week averages %s kcal per dinner." % (dinner, avg))
    return "نصيبك من العشا حوالي %s كالوري (30%% من يومك). متوسط الأسبوع ده %s كالوري للوجبة." % (dinner, avg)


BADGES = {
    "en": {"app_store": "Download on the App Store", "play": "Get it on Google Play", "web": "Open app"},
    "ar": {"app_store": 'حمّل من <bdi class="ltr">App Store</bdi>', "play": 'حمّل من <bdi class="ltr">Google Play</bdi>', "web": "افتح التطبيق"},
}

# The six window stickers: dish art id, rotation, one thing the app does, and a small line under it.
STICKERS = {
    "en": [
        {"id": "koshari", "r": "-4deg", "alt": "Koshari", "tag": "21 EGP", "sub": "per serving"},
        {"id": "om_ali", "r": "3deg", "alt": "Om Ali", "tag": "Plan all 7 days", "sub": "meal planner"},
        {"id": "molokhia_chicken", "r": "-2deg", "alt": "Molokhia with chicken", "tag": "One shopping list", "sub": "made for you"},
        {"id": "fattah", "r": "3.5deg", "alt": "Fattah", "tag": "عربي + English", "sub": "right to left too"},
        {"id": "ful_medames", "r": "-3deg", "alt": "Ful medames", "tag": "Free to start", "sub": "upgrade is optional"},
        {"id": "kofta_meshwiya", "r": "2.5deg", "alt": "Grilled kofta", "tag": "+ Calories and macros", "sub": "Molokheya+", "plus": True},
    ],
    "ar": [
        {"id": "koshari", "r": "-4deg", "alt": "كشري", "tag": "21 جنيه", "sub": "للطبق"},
        {"id": "om_ali", "r": "3deg", "alt": "أم علي", "tag": "خطط الأسبوع كله", "sub": "مخطط الوجبات"},
        {"id": "molokhia_chicken", "r": "-2deg", "alt": "ملوخية بالفراخ", "tag": "قائمة تسوق واحدة", "sub": "بتتكتب لوحدها"},
        {"id": "fattah", "r": "3.5deg", "alt": "فتة", "tag": "عربي وإنجليزي", "sub": "غيّر اللغة في أي وقت"},
        {"id": "ful_medames", "r": "-3deg", "alt": "فول مدمس", "tag": "ابدأ مجانا", "sub": "والاشتراك اختياري"},
        {"id": "kofta_meshwiya", "r": "2.5deg", "alt": "كفتة مشوية", "tag": "+ سعرات وماكروز", "sub": "Molokheya+", "plus": True},
    ],
}

TICKER = {
    "en": ["Real Egyptian recipes", "Weekly meal planner", "One shopping list", "Cost per serving in EGP",
           "Save the dishes you love", "Log what you cooked", 'Calories and macros with <bdi class="ltr">Molokheya+</bdi>',
           "Allergy filters", "Swap any meal", "Arabic and English"],
    "ar": ["وصفات مصرية حقيقية", "مخطط وجبات أسبوعي", "قائمة تسوق واحدة", "تكلفة كل طبق بالجنيه",
           "احفظ الأكلات اللي بتحبها", "سجّل اللي طبخته", 'سعرات وماكروز مع <bdi class="ltr">Molokheya+</bdi>',
           "فلترة الحساسية", "بدّل أي وجبة", "عربي وإنجليزي"],
}

TICKETS = {
    "en": [
        {"a": "Step 1", "b": "Plan", "h": "Pick your dinners",
         "p": "Browse real Egyptian recipes and drop them into your week, day by day.",
         "ex": [("Sat · Koshari", "21 EGP"), ("Sun · Ful Medames", "8 EGP")]},
        {"a": "Step 2", "b": "List", "h": "Get one shopping list",
         "p": "Every ingredient from the week, added up and scaled to how many you are feeding.",
         "ex": [("Rice", "1 kg"), ("Brown lentils", "500 g")]},
        {"a": "Step 3", "b": "Shop", "h": "Know the cost first",
         "p": "See the price per serving and the weekly total before any money is spent.",
         "ex": [("Week total", "104 EGP"), ("Average per dinner", "20.8 EGP")]},
    ],
    "ar": [
        {"a": "الخطوة 1", "b": "خطط", "h": "اختار غداك",
         "p": "دوّر في وصفات مصرية حقيقية وحطها في أسبوعك يوم بيوم.",
         "ex": [("السبت · كشري", "21 جنيه"), ("الأحد · فول مدمس", "8 جنيه")]},
        {"a": "الخطوة 2", "b": "القائمة", "h": "خد قائمة تسوق واحدة",
         "p": "كل مكونات الأسبوع متجمعة، والكميات متظبطة على عدد اللي هتأكلهم.",
         "ex": [("رز", "1 كجم"), ("عدس بني", "500 جم")]},
        {"a": "الخطوة 3", "b": "اشتري", "h": "اعرف التكلفة الأول",
         "p": "شوف سعر الطبق وإجمالي الأسبوع قبل ما تصرف جنيه.",
         "ex": [("إجمالي الأسبوع", "104 جنيه"), ("متوسط الوجبة", "20.8 جنيه")]},
    ],
}

# What the phone section says while its frames are drawings, not screenshots. Never "screens from the app".
APP_P_MOCK = {"en": "An illustration of the planner, the shopping list and a recipe.",
              "ar": "رسم توضيحي للمخطط وقايمة التسوق ووصفة."}

# Three phone frames. `shot` is the file that replaces the mock screen once real screenshots exist.
PHONES = {
    "en": [
        {"shot": "plan", "bar": "This week", "img": "fattah", "h": "Fattah", "chip": "52 EGP per serving",
         "lines": [("Mon", "Fattah"), ("Tue", "Taameya")], "slot": "Plan"},
        {"shot": "list", "bar": "Shopping list", "img": "mahshi_wara2_enab", "h": "Stuffed Grape Leaves",
         "chip": "17 EGP per serving", "lines": [("Grape leaves", "1 jar"), ("Rice", "300 g")],
         "slot": "List"},
        {"shot": "recipe", "bar": "Recipe", "img": "kofta_meshwiya", "h": "Grilled Kofta Skewers",
         "chip": "54 EGP per serving", "lines": [("Minced beef", "400 g"), ("Onion", "1")],
         "slot": "Recipe"},
    ],
    "ar": [
        {"shot": "plan", "bar": "الأسبوع ده", "img": "fattah", "h": "فتة", "chip": "52 جنيه للطبق",
         "lines": [("الاثنين", "فتة"), ("الثلاثاء", "طعمية")], "slot": "خطة"},
        {"shot": "list", "bar": "قائمة التسوق", "img": "mahshi_wara2_enab", "h": "محشي ورق عنب",
         "chip": "17 جنيه للطبق", "lines": [("ورق عنب", "برطمان"), ("رز", "300 جم")],
         "slot": "قائمة"},
        {"shot": "recipe", "bar": "وصفة", "img": "kofta_meshwiya", "h": "كفتة مشوية",
         "chip": "54 جنيه للطبق", "lines": [("لحمة مفرومة", "400 جم"), ("بصل", "1")],
         "slot": "وصفة"},
    ],
}
