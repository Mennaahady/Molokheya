"""Copy for the second set of brand posts, the ones with their own layouts.

promo_copy.py holds the statement posts, which all share one composition: kicker,
two-line headline, support line, closer. That template is right for a statement
and wrong for everything else, so these ten each get a layout of their own while
staying inside the same green world.

Same two rules as promo_copy.py. No install call to action, because the app is
not launched. No harakat on anything drawn, because the reshaper keeps them and
at display size a mark collides with the letter under it; `body` is caption text
and may carry them.

`layout` names the draw function in promo_cards.py. Copy that a layout does not
use is simply absent rather than left empty.
"""

POSTERS = {
    # 1. The dish the brand is named after, at a size nothing else gets.
    "dish": {
        "layout": "oversized",
        "ar": {"word": "ملوخية",
               "above": "الأكلة",
               "below": "الاسم جه من هنا.",
               "body": "ملوخية. أكلة بتتعمل في كل بيت مصري تقريبا، "
                       "وكل بيت متأكد إن طريقته هي الصح.\n\n"
                       "اخترنا الاسم ده لأنه مش محتاج شرح لحد هنا. "
                       "وده بالظبط نوع الأكل اللي التطبيق كله مبني عليه.",
               "tags": "#ملوخية #أكل_مصري #اكل_بيتي #مطبخ_مصري"},
        "en": {"word": "Molokheya",
               "above": "The dish",
               "below": "The name came from here.",
               "body": "Molokheya. A dish cooked in nearly every Egyptian home, "
                       "and every home is certain its own way is the right one.\n\n"
                       "We took the name because it needs no explaining to anyone "
                       "here. And that is exactly the kind of food the whole app "
                       "is built on.",
               "tags": "#Molokheya #EgyptianFood #HomeCooking"},
    },
    # 2. A wall of real dish names, pulled from the catalogue at render time.
    "names": {
        "layout": "wall",
        "ar": {"kicker": "اللي جوه",
               "closer": "أكل بأسماءه.",
               "body": "دي مش قايمة كاملة، دي بس شوية أسماء من اللي جوه.\n\n"
                       "كل واحدة منهم اتكتبت بالمكونات والكميات والوقت "
                       "والتكلفة، واتراجعت. مفيش حاجة مولّدة، ومفيش حاجة "
                       "منقولة.",
               "tags": "#ملوخية #وصفات_مصرية #أكل_مصري #اكل_بيتي"},
        "en": {"kicker": "What is inside",
               "closer": "Food under its own names.",
               "body": "Not the full list, just some of the names inside.\n\n"
                       "Every one of them was written out with ingredients, "
                       "quantities, timings and cost, then checked. Nothing "
                       "generated, nothing lifted.",
               "tags": "#Molokheya #EgyptianRecipes #HomeCooking"},
    },
    # 3. The five categories, as a list rather than a claim about a list.
    "categories": {
        "layout": "list",
        "ar": {"kicker": "التصنيفات",
               "items": ["فطار", "غدا", "شوربة", "طبق جنبي", "حلو"],
               "closer": "خمسة. مش أكتر.",
               "body": "خمس تصنيفات بس: فطار، غدا، شوربة، طبق جنبي، حلو.\n\n"
                       "مش عشان مفيش غيرهم، لكن عشان دي الطريقة اللي أي حد "
                       "بيفكر بيها وهو بيرتب أكل البيت. مفيش داعي لحاجة أعقد من كده.",
               "tags": "#ملوخية #أكل_مصري #تخطيط_وجبات #اكل_بيتي"},
        "en": {"kicker": "The categories",
               "items": ["Breakfast", "Main dish", "Soup", "Side", "Dessert"],
               "closer": "Five. That is all.",
               "body": "Five categories: breakfast, main dish, soup, side, "
                       "dessert.\n\nNot because nothing else exists, but because "
                       "that is how anyone actually thinks when they plan a "
                       "household's food. Nothing more complicated is needed.",
               "tags": "#Molokheya #MealPlanning #EgyptianFood"},
    },
    # 4. A real count. 95 is what is in seed/seed_data, read at render time.
    "count": {
        "layout": "numeral",
        "ar": {"above": "الوصفات",
               "below": "وصفة مصرية، كل واحدة اتكتبت بالإيد.",
               "closer": "العدد هيكبر. الشغل مش هيتغير.",
               "body": "95 وصفة مصرية، كل واحدة فيهم اتكتبت وراجعها حد.\n\n"
                       "العدد ده هيكبر مع الوقت، بس بنفس الطريقة: "
                       "وصفة وصفة، مش دفعة واحدة.",
               "tags": "#ملوخية #وصفات_مصرية #أكل_مصري #صنع_في_مصر"},
        "en": {"above": "The recipes",
               "below": "Egyptian recipes, every one written by hand.",
               "closer": "The number will grow. The method will not.",
               "body": "95 Egyptian recipes, each one written and checked by a "
                       "person.\n\nThat number will grow over time, but the same "
                       "way it got here: one recipe at a time, not in a batch.",
               "tags": "#Molokheya #EgyptianRecipes #MadeInEgypt"},
    },
    # 5. A seal rather than a sentence.
    "stamp": {
        "layout": "seal",
        "ar": {"top": "صنع في مصر",
               "bottom": "لمطابخ مصرية",
               "closer": "من هنا، ولحد هنا.",
               "body": "صنع في مصر، لمطابخ مصرية.\n\n"
                       "مش تطبيق أجنبي اتترجم، ومش قايمة أكل عالمي "
                       "اتحطلها اسم مصري. اتعمل هنا، للأكل اللي بيتعمل هنا.",
               "tags": "#ملوخية #صنع_في_مصر #أكل_مصري #مطبخ_مصري"},
        "en": {"top": "Made in Egypt",
               "bottom": "For Egyptian kitchens",
               "closer": "From here, for here.",
               "body": "Made in Egypt, for Egyptian kitchens.\n\n"
                       "Not a foreign app with translated labels, and not a global "
                       "recipe list wearing an Egyptian name. Built here, for the "
                       "food that gets cooked here.",
               "tags": "#Molokheya #MadeInEgypt #Egypt #EgyptianFood"},
    },
    # 6. Two halves, because the idea is a contrast.
    "contrast": {
        "layout": "split",
        "ar": {"kicker": "الفرق",
               "left": "مش أكل صور.",
               "right": "أكل بيوت.",
               "closer": "الفرق ده هو كل الحكاية.",
               "body": "فيه أكل اتعمل عشان الصورة، وفيه أكل اتعمل عشان "
                       "الناس تاكله. الاتنين مش نفس الحاجة.\n\n"
                       "ملوخية كلها من النوع التاني.",
               "tags": "#ملوخية #اكل_بيتي #أكل_مصري #مطبخ_مصري"},
        "en": {"kicker": "The difference",
               "left": "Not food for photos.",
               "right": "Food for homes.",
               "closer": "That difference is the whole thing.",
               "body": "There is food made to be photographed, and food made to be "
                       "eaten. They are not the same thing.\n\n"
                       "Molokheya is entirely the second kind.",
               "tags": "#Molokheya #HomeCooking #EgyptianFood"},
    },
    # 7. Almost nothing on the card. The restraint is the message.
    "slow": {
        "layout": "minimal",
        "ar": {"line": "بنشتغل بالراحة.",
               "closer": "عشان يطلع صح.",
               "body": "التطبيق واخد وقت، وده مقصود.\n\n"
                       "كل وصفة بتتكتب وتتراجع، وكل رقم بيتحسب من المكونات. "
                       "ده أبطأ من إننا نملاه بسرعة، بس اللي هيستخدمه "
                       "هيلاقي حاجة تستاهل.",
               "tags": "#ملوخية #صنع_في_مصر #أكل_مصري"},
        "en": {"line": "We are taking our time.",
               "closer": "So it comes out right.",
               "body": "The app is taking a while, and that is deliberate.\n\n"
                       "Every recipe gets written and checked, and every number "
                       "gets computed from the ingredients. That is slower than "
                       "filling it quickly, but whoever ends up using it will find "
                       "something worth having.",
               "tags": "#Molokheya #MadeInEgypt #ComingSoon"},
    },
    # 8. A sentiment, set as a quote.
    "homes": {
        "layout": "quote",
        "ar": {"quote": "كل بيت وله طريقته.",
               "attrib": "واحنا بدأنا من الأشهر.",
               "body": "مفيش وصفة واحدة صح. الملوخية نفسها بتتعمل "
                       "بطرق مختلفة من بيت لبيت، وكل واحدة منهم صح "
                       "في بيتها.\n\n"
                       "بدأنا من الطريقة الأشهر، وعارفين إن بيتك "
                       "ممكن يعملها غير كده. ده مش غلط، ده المفروض.",
               "tags": "#ملوخية #أكل_مصري #اكل_بيتي #وصفات_مصرية"},
        "en": {"quote": "Every home has its own way.",
               "attrib": "We started from the most common one.",
               "body": "There is no single correct recipe. Molokheya itself is "
                       "made differently from house to house, and each version is "
                       "right in its own house.\n\n"
                       "We started from the most common way, knowing your home "
                       "might do it differently. That is not a mistake. That is "
                       "the point.",
               "tags": "#Molokheya #EgyptianFood #HomeCooking"},
    },
    # 9. Two scripts, mirrored, because the app is both.
    "bilingual": {
        "layout": "mirror",
        "ar": {"kicker": "اللغة",
               "a": "عربي",
               "b": "English",
               "closer": "اقرأها زي ما تحب.",
               "body": "التطبيق بالعربي وبالإنجليزي، وكل وصفة "
                       "ليها اسمها بالاتنين.\n\n"
                       "مش ترجمة آلية. الاتنين اتكتبوا.",
               "tags": "#ملوخية #أكل_مصري #وصفات_مصرية #صنع_في_مصر"},
        "en": {"kicker": "Language",
               "a": "English",
               "b": "عربي",
               "closer": "Read it whichever way you like.",
               "body": "The app is in Arabic and English, and every recipe carries "
                       "its name in both.\n\nNot machine translation. Both were "
                       "written.",
               "tags": "#Molokheya #EgyptianRecipes #Bilingual"},
    },
    # 10. The second post that asks for a reply, and the only one that asks for
    #     something specific enough to act on.
    "ask": {
        "layout": "question",
        "ar": {"kicker": "سؤال",
               "question": "أكلة بيتك اللي محدش بيعملها زيكم؟",
               "closer": "اكتبها في الكومنتات.",
               "body": "كل بيت عنده أكلة بيعملها بطريقة مالهاش مثيل، "
                       "وغالبا الطريقة دي مكتوبة في دماغ حد بس.\n\n"
                       "قولنا عليها. بنجمع، وبنقرا كل حاجة.",
               "tags": "#ملوخية #أكل_مصري #اكل_بيتي #وصفات_مصرية"},
        "en": {"kicker": "A question",
               "question": "Which dish does your house make like nobody else?",
               "closer": "Put it in the comments.",
               "body": "Every home has a dish it makes in a way no one else does, "
                       "and usually that method lives in one person's head.\n\n"
                       "Tell us about it. We are collecting, and we read all of "
                       "it.",
               "tags": "#Molokheya #EgyptianFood #HomeCooking"},
    },
}
