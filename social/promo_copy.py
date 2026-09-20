"""Every word that appears on a brand card, and nothing that draws one.

Copy lives apart from rendering because it gets argued with far more often than
the layout does. Editing a headline should not mean opening a file full of
pixel coordinates, and a reviewer who does not read Python should still be able
to read this one.

Two rules hold across everything in here:

**No install call to action.** The app is not launched. Cards close on "follow
along" rather than a link in bio, because a call to action that goes nowhere
costs more trust than the click it would have earned.

**No harakat in anything drawn on a card.** The reshaper preserves them and at
display size a mark collides with the letter under it: مجانًا rendered as
something reading مجائا. The `body` fields are captions, set by the platform's
own text engine, so those keep their diacritics.

Where the brand already says something on landing/index.html, that wording is
reused rather than rewritten, so the page and the account tell one story.
"""

# Each entry is one post. `lines` is the headline, held over two lines; `support`
# is the sentence under it; `closer` is the brand line near the bottom; `body` is
# the caption, which is the only field that may carry diacritics.
STATEMENTS = {
    "why": {
        # The question people literally type. Live Egyptian autocomplete carries
        # `اعمل اكل ايه النهارده`, so this is not a copywriter's guess at the
        # problem, it is the problem in the words it gets asked in.
        "ar": {"kicker": "ليه ملوخية",
               "lines": ["كل يوم،", "نفس السؤال."],
               "support": "نعمل إيه النهاردة؟",
               "closer": "ملوخية اتعملت عشان السؤال ده.",
               "body": "نعمل إيه النهاردة؟ سؤال بيتسأل كل يوم في كل بيت، "
                       "وغالبا بيتجاوب عليه وإحنا واقفين قدام التلاجة.\n\n"
                       "ملوخية اتعملت عشان السؤال ده يبقى متجاوب عليه من بدري، "
                       "لأسبوع كامل، وبأكل بيتي حقيقي.",
               "tags": "#ملوخية #أكل_مصري #اكل_بيتي #نعمل_ايه_النهاردة #مطبخ_مصري"},
        "en": {"kicker": "Why Molokheya",
               "lines": ["The same question,", "every single day."],
               "support": "What are we cooking tonight?",
               "closer": "Molokheya exists for that question.",
               "body": "What are we cooking tonight? It gets asked every day in "
                       "every household, and it usually gets answered standing in "
                       "front of an open fridge.\n\n"
                       "Molokheya exists so that question is already answered, a "
                       "week at a time, with real home cooking.",
               "tags": "#Molokheya #EgyptianFood #HomeCooking #MealPlanning"},
    },
    "algorithm": {
        # Straight off the landing page, which already says the catalogue is
        # "organized by category, not algorithm".
        "ar": {"kicker": "قايمة مختارة",
               "lines": ["مرتب بالتصنيف،", "مش بالخوارزمية."],
               "support": "أكل الناس بتعمله فعلا في بيوتها.",
               "closer": "ملوخية. أكل بيتي حقيقي.",
               "body": "قايمة الأكل مرتبة بالتصنيف: فطار، غدا، شوربة، طبق جنبي، حلو. "
                       "زي ما أي حد بيفكر في أكل بيته، مش زي ما خوارزمية بترتب.\n\n"
                       "والأكل اللي جواها أكل الناس بتعمله فعلا، "
                       "مش أكل اتكتب عشان يملا صفحة.",
               "tags": "#ملوخية #وصفات_مصرية #اكل_بيتي #مطبخ_مصري"},
        "en": {"kicker": "A curated catalog",
               "lines": ["Organized by category,", "not algorithm."],
               "support": "Dishes people actually cook at home.",
               "closer": "Molokheya. Real home cooking.",
               "body": "The catalog is organized the way anyone thinks about "
                       "feeding a household: breakfast, main dish, soup, side, "
                       "dessert. Not by what an algorithm decides should surface "
                       "today.\n\nAnd the dishes in it are ones people actually "
                       "cook, not ones written to fill a page.",
               "tags": "#Molokheya #EgyptianRecipes #HomeCooking"},
    },
    "human": {
        # The positive form of the landing page's AI promise. The name card
        # states the negative; this one states who did write them.
        "ar": {"kicker": "الوصفات",
               "lines": ["الوصفات دي", "كتبها ناس."],
               "support": "مش موديل، ومش نسخ ولصق.",
               "closer": "عشان كده بنثق فيها.",
               "body": "كل وصفة في ملوخية كتبها وراجعها حد. "
                       "مفيش وصفة واحدة مولّدة بالذكاء الاصطناعي، "
                       "ومفيش وصفة اتنقلت من موقع تاني عشان تملا مكان.\n\n"
                       "ده أبطأ، وده مقصود. الأكل اللي بتاكله مش المكان "
                       "اللي تستعجل فيه.",
               "tags": "#ملوخية #وصفات_مصرية #اكل_بيتي #صنع_في_مصر"},
        "en": {"kicker": "The recipes",
               "lines": ["People wrote", "these recipes."],
               "support": "Not a model. Not copy and paste.",
               "closer": "That is why we trust them.",
               "body": "Every recipe in Molokheya was written and checked by a "
                       "person. Not one of them is AI-generated, and not one was "
                       "lifted from another site to fill a slot.\n\n"
                       "That is slower, and it is deliberate. What you feed your "
                       "family is not the place to cut corners.",
               "tags": "#Molokheya #EgyptianRecipes #NoAI #HomeCooking"},
    },
    "budget": {
        # `اكل اقتصادي على قد الايد` is a live Egyptian query with a long tail.
        # This is the belief underneath it, not the feature that serves it.
        "ar": {"kicker": "على قد الإيد",
               "lines": ["الأكل الكويس", "مش لازم يكون غالي."],
               "support": "على قد الإيد، وبنفس الجودة.",
               "closer": "أكل بيتي، في حدود الميزانية.",
               "body": "أغلب الأكل المصري اللي الناس بتحبه أصلا أكل بسيط: "
                       "عدس، فول، كشري، خضار. مش محتاج يبقى غالي عشان يبقى كويس.\n\n"
                       "ملوخية مبنية على الفكرة دي: أكل بيتي حقيقي، "
                       "على قد الإيد، من غير ما حد يحس إنه بيتنازل.",
               "tags": "#ملوخية #اكل_اقتصادي #على_قد_الايد #توفير #أكل_مصري"},
        "en": {"kicker": "Within your means",
               "lines": ["Good food does not", "have to be expensive."],
               "support": "Affordable, without cutting quality.",
               "closer": "Real home cooking, on a real budget.",
               "body": "Most of the Egyptian food people love is already simple: "
                       "lentils, ful, koshari, vegetables. It does not need to be "
                       "expensive to be good.\n\nMolokheya is built on that idea. "
                       "Real home cooking, within your means, without anyone "
                       "feeling like they settled.",
               "tags": "#Molokheya #BudgetCooking #EgyptianFood #HomeCooking"},
    },
    "egyptian": {
        "ar": {"kicker": "من مصر",
               "lines": ["مصري،", "من غير اعتذار."],
               "support": "كشري، ملوخية، فول، بشاميل.",
               "closer": "صنع في مصر، لمطابخ مصرية.",
               "body": "ملوخية مش تطبيق أجنبي اتترجم. "
                       "الأكل اللي جواه أكل مصري، بأسماءه، "
                       "وبالطريقة اللي بيتعمل بيها في البيوت هنا.\n\n"
                       "صنع في مصر، لمطابخ مصرية.",
               "tags": "#ملوخية #أكل_مصري #صنع_في_مصر #مطبخ_مصري #وصفات_مصرية"},
        "en": {"kicker": "From Egypt",
               "lines": ["Egyptian,", "without apology."],
               "support": "Koshari, molokheya, ful, bechamel.",
               "closer": "Made in Egypt, for Egyptian kitchens.",
               "body": "Molokheya is not a foreign app with the labels swapped. "
                       "The food inside it is Egyptian, under its own names, made "
                       "the way it is actually made in homes here.\n\n"
                       "Made in Egypt, for Egyptian kitchens.",
               "tags": "#Molokheya #MadeInEgypt #EgyptianFood #Egypt"},
    },
    "numbers": {
        # The project's own working rule, turned outward. Every figure on a card
        # is computed from seed data precisely so this claim holds.
        "ar": {"kicker": "الأرقام",
               "lines": ["لو مكتوب،", "يبقى متحسب."],
               "support": "الأسعار والسعرات، مش تخمين.",
               "closer": "متحسبة، مش متخمنة.",
               "body": "أي رقم هتشوفه في ملوخية، سعر أو سعرات، "
                       "متحسب من المكونات نفسها، واحد واحد.\n\n"
                       "مفيش رقم مكتوب بالتقريب عشان يبان حلو. "
                       "لو مش متأكدين منه، مش بنكتبه.",
               "tags": "#ملوخية #سعرات_حرارية #اكل_اقتصادي #أكل_صحي"},
        "en": {"kicker": "The numbers",
               "lines": ["If it is written,", "it was calculated."],
               "support": "Prices and calories, never guessed.",
               "closer": "Counted, not guessed.",
               "body": "Every number in Molokheya, whether a price or a calorie "
                       "figure, is computed from the ingredients themselves, one "
                       "by one.\n\nNothing is rounded into place because it looks "
                       "better that way. If we are not sure of a figure, we do not "
                       "publish it.",
               "tags": "#Molokheya #CalorieCounting #BudgetCooking"},
    },
    "soon": {
        "ar": {"kicker": "قريب",
               "lines": ["لسه مانزلناش.", "بس قربنا."],
               "support": "تابعنا عشان تعرف أول ما ينزل.",
               "closer": "ملوخية. قريب.",
               "body": "التطبيق لسه مانزلش، واحنا مش مستعجلين ننزله ناقص.\n\n"
                       "تابعنا هنا، وأول ما يبقى جاهز هتعرفوا من الصفحة دي "
                       "قبل أي حد.",
               "tags": "#ملوخية #قريبا #أكل_مصري #صنع_في_مصر"},
        "en": {"kicker": "Soon",
               "lines": ["Not launched yet.", "Getting close."],
               "support": "Follow along to hear when it lands.",
               "closer": "Molokheya. Coming soon.",
               "body": "The app is not out yet, and we are not in a hurry to ship "
                       "it half-finished.\n\nFollow along here, and when it is "
                       "ready you will hear it from this page first.",
               "tags": "#Molokheya #ComingSoon #EgyptianFood"},
    },
    "beginning": {
        # The only card that asks for a reply. A pre-launch account with no
        # product has comments as its one real signal, so one post in ten opens
        # the floor rather than making a statement.
        "ar": {"kicker": "من الأول",
               "lines": ["احنا لسه", "في الأول."],
               "support": "وده أحسن وقت تكون معانا فيه.",
               "closer": "ملوخية، من أول يوم.",
               "body": "الصفحة دي بتبدأ من الصفر، وده مقصود. "
                       "عايزين اللي هيستخدم ملوخية يكون شايف إزاي اتبنت، "
                       "مش بس النسخة النهائية.\n\n"
                       "لو عندك أكلة شايف إنها لازم تكون موجودة، "
                       "اكتبها في الكومنتات. بنقرا كل حاجة.",
               "tags": "#ملوخية #أكل_مصري #اكل_بيتي #مطبخ_مصري"},
        "en": {"kicker": "From the start",
               "lines": ["We are still", "at the beginning."],
               "support": "Which is the best time to be here.",
               "closer": "Molokheya, from day one.",
               "body": "This page is starting from zero, on purpose. We would "
                       "rather the people who end up using Molokheya saw how it "
                       "was built, not just the finished version.\n\n"
                       "If there is a dish you think has to be in there, put it in "
                       "the comments. We read all of it.",
               "tags": "#Molokheya #EgyptianFood #HomeCooking #BuildInPublic"},
    },
}
