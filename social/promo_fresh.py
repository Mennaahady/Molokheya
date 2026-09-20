"""Fresh posts, and the varied sign-offs the first two sets lacked.

The first twenty repeated themselves in three ways. `صنع في مصر` carried two
whole posts, `أكل بيتي حقيقي` closed three, and every single card ended on the
same line, `تابعنا، التطبيق قريب`, with every caption ending on the same
sentence after it. Twenty posts that finish identically read as one post sent
twenty times, whatever the art does.

So this file holds two things: eight posts that go somewhere the others do not,
and a rotation of sign-offs so no two consecutive cards close the same way.

The new posts lean on Egyptian food culture rather than on the product. A
household argument about molokheya, Friday lunch, the turn in the weather, a
grandmother's recipe going unwritten. None of it describes a feature, and none
of it can be written by someone who has not eaten here.
"""

# Sign-offs. Assigned in order so consecutive posts never repeat one, rather
# than at random, which lands two the same about a fifth of the time.
CTAS = {
    "ar": [
        "تابعنا، التطبيق قريب.",
        "قريب. تابعنا.",
        "التطبيق في الطريق.",
        "تابعنا عشان تعرف الأول.",
        "لسه بدري، بس قربنا.",
        "خلي عينك علينا.",
    ],
    "en": [
        "Follow along. Launching soon.",
        "Coming soon. Follow along.",
        "The app is on its way.",
        "Follow so you hear it first.",
        "Not long now.",
        "Keep an eye on us.",
    ],
}


def cta_for(index, lang):
    return CTAS[lang][index % len(CTAS[lang])]


FRESH = {
    # The household argument. Nearly every Egyptian family has a position on
    # this and most will say so, which is what an engagement post is for.
    "debate": {
        "layout": "question",
        "ar": {"kicker": "الخلاف",
               "question": "الملوخية بالأرانب ولا بالفراخ؟",
               "closer": "مفيش إجابة، بس فيه آراء.",
               "body": "السؤال ده بيقسم البيوت. فيه ناس الملوخية عندها "
                       "مالهاش غير الأرانب، وفيه ناس الفراخ عندها هي الأصل، "
                       "وفيه ناس بتاكلها سادة وخلاص.\n\n"
                       "إحنا مش هنحكم. بس فضولنا مولعة. قول رأيك.",
               "tags": "#ملوخية #أكل_مصري #اكل_بيتي #مطبخ_مصري"},
        "en": {"kicker": "The argument",
               "question": "Molokheya with rabbit or with chicken?",
               "closer": "No answer. Plenty of opinions.",
               "body": "This one divides households. For some families molokheya "
                       "means rabbit and nothing else. For others chicken is the "
                       "original. Others eat it plain and are happy.\n\n"
                       "We are not judging. We are curious. Say your piece.",
               "tags": "#Molokheya #EgyptianFood #HomeCooking"},
    },
    # Friday lunch is the one meal of the week that is planned rather than
    # improvised, which is the closest thing in Egyptian life to what the app does.
    "friday": {
        "layout": "oversized",
        "ar": {"word": "الجمعة",
               "above": "أكلة الأسبوع",
               "below": "الأكلة الوحيدة اللي بتتخطط لها.",
               "closer": "واحنا شايفين إن باقي الأسبوع يستاهل كمان.",
               "body": "غدا الجمعة بيتقرر من بدري. الناس بتفكر فيه، "
                       "وبتشتري له، وبتستنى عليه.\n\n"
                       "وباقي الأسبوع؟ بيتقرر وإحنا واقفين قدام التلاجة الساعة سبعة. "
                       "إحنا شايفين إن الستة أيام التانية يستاهلوا نفس التفكير.",
               "tags": "#ملوخية #غدا_الجمعة #أكل_مصري #اكل_بيتي"},
        "en": {"word": "Friday",
               "above": "The meal of the week",
               "below": "The one meal that actually gets planned.",
               "closer": "The other six deserve the same.",
               "body": "Friday lunch gets decided early. People think about it, "
                       "shop for it, wait for it.\n\n"
                       "And the rest of the week? Decided at seven in the evening "
                       "in front of an open fridge. We think the other six days "
                       "deserve the same thought.",
               "tags": "#Molokheya #EgyptianFood #FridayLunch #MealPlanning"},
    },
    # Seasonal, and true of the weeks this set goes out in.
    "winter": {
        "layout": "minimal",
        "ar": {"line": "الجو برد.",
               "closer": "وقت الشوربة.",
               "body": "أول ما الجو يبرد، السفرة بتتغير. الشوربة بترجع، "
                       "والحلة بتقعد على النار أكتر، والأكل بيبقى أتقل شوية.\n\n"
                       "التطبيق فيه 13 شوربة وطبق حلة، وكلهم مستنيين الشتا.",
               "tags": "#ملوخية #شوربة #أكل_شتوي #اكل_بيتي #أكل_مصري"},
        "en": {"line": "It has turned cold.",
               "closer": "Soup weather.",
               "body": "The table changes as soon as it cools down. Soup comes "
                       "back, the pot sits on the heat longer, the food gets a "
                       "little heavier.\n\n"
                       "There are 13 soups and stews in the app, all of them "
                       "waiting for winter.",
               "tags": "#Molokheya #SoupSeason #EgyptianFood #HomeCooking"},
    },
    # The most serious idea in the set: recipes disappear when nobody writes
    # them down. It is also, honestly, part of why the catalogue exists.
    "grandmother": {
        "layout": "quote",
        "ar": {"quote": "أحسن وصفة، وصفة تيتة.",
               "attrib": "ومحدش كتبها.",
               "closer": "بنكتبها قبل ما تضيع.",
               "body": "أحسن الوصفات المصرية مش مكتوبة في أي مكان. "
                       "عايشة في دماغ ست كبيرة، وبتتنقل بالنظر وبالذوق، "
                       "وبتضيع شوية كل جيل.\n\n"
                       "جزء كبير من شغلنا هو ده بالظبط: نقعد، ونسأل، "
                       "ونكتب، بالكميات والوقت، قبل ما حد يحتاجها ومايلاقيهاش.",
               "tags": "#ملوخية #وصفات_مصرية #أكل_مصري #تراث #اكل_بيتي"},
        "en": {"quote": "The best recipe is your grandmother's.",
               "attrib": "And nobody wrote it down.",
               "closer": "We are writing them down.",
               "body": "The best Egyptian recipes are not written anywhere. They "
                       "live in one woman's head, pass on by watching and tasting, "
                       "and lose a little with every generation.\n\n"
                       "A large part of the work is exactly this: sitting down, "
                       "asking, and writing it out with quantities and timings, "
                       "before someone needs it and cannot find it.",
               "tags": "#Molokheya #EgyptianRecipes #Heritage #HomeCooking"},
    },
    # A second real figure, and a different kind of one: 95 is the output, 75 is
    # the work underneath it.
    "ingredients": {
        "layout": "numeral",
        "ar": {"figure": "ingredients",
               "above": "المكونات",
               "below": "مكون، كل واحد بسعره ووزنه وقيمته.",
               "closer": "دي الشغلانة اللي محدش بيشوفها.",
               "body": "95 وصفة مبنية على 75 مكون، وكل مكون منهم "
                       "له سعره ووزنه وقيمته الغذائية مكتوبين.\n\n"
                       "الجزء ده محدش بيشوفه، وهو اللي بيخلي أي رقم "
                       "في التطبيق يبقى ليه معنى.",
               "tags": "#ملوخية #أكل_مصري #سعرات_حرارية #اكل_بيتي"},
        "en": {"figure": "ingredients",
               "above": "The ingredients",
               "below": "ingredients, each with its price, weight and nutrition.",
               "closer": "The part nobody sees.",
               "body": "95 recipes are built on 75 ingredients, and every one of "
                       "them carries its own price, weight and nutritional "
                       "values.\n\nNobody sees this part. It is the part that "
                       "makes every other number in the app mean something.",
               "tags": "#Molokheya #EgyptianRecipes #MadeInEgypt"},
    },
    # Regional difference, which is the same point as `homes` at a larger scale
    # and with a much better shape for a mirrored card.
    "regional": {
        "layout": "mirror",
        "ar": {"kicker": "نفس الطبق",
               "a": "إسكندراني",
               "b": "صعيدي",
               "closer": "نفس الاسم، مزاجين.",
               "body": "الطبق الواحد بيتغير وإنت ماشي في البلد. "
                       "الكبدة إسكندراني حاجة، وفي الصعيد حاجة تانية، "
                       "والاتنين صح.\n\n"
                       "بدأنا من النسخة الأشهر في كل طبق. "
                       "لو بلدكم بتعملها غير كده، قولولنا.",
               "tags": "#ملوخية #أكل_مصري #كبدة_اسكندراني #اكل_بيتي"},
        "en": {"kicker": "The same dish",
               "a": "Alexandria",
               "b": "Upper Egypt",
               "closer": "One name, two tempers.",
               "body": "A single dish changes as you travel the country. "
                       "Alexandrian liver is one thing, Upper Egyptian liver is "
                       "another, and both are right.\n\n"
                       "We started from the most common version of each. If your "
                       "region does it differently, tell us.",
               "tags": "#Molokheya #EgyptianFood #Alexandria #HomeCooking"},
    },
    # Decision fatigue, which is a different claim from `why`: that one names the
    # question, this one names the cost of answering it badly every day.
    "decision": {
        "layout": "split",
        "ar": {"kicker": "الحقيقة",
               "left": "أصعب حاجة مش الطبخ.",
               "right": "القرار.",
               "closer": "الطبخ نص ساعة. القرار بياخد الأسبوع كله.",
               "body": "الطبخ نفسه مش المشكلة. ناس كتير بتطبخ كويس "
                       "ومبتتعبش فيه.\n\n"
                       "اللي بيتعب إنك تقرر، كل يوم، من غير ما تكرر، "
                       "وإنت عارف إن فيه ميزانية، وفيه حد مبيحبش حاجة، "
                       "وفيه وقت مش موجود. ده اللي بناخده من على دماغك.",
               "tags": "#ملوخية #تخطيط_وجبات #اكل_بيتي #أكل_مصري"},
        "en": {"kicker": "The truth",
               "left": "Cooking is not the hard part.",
               "right": "Deciding is.",
               "closer": "Cooking takes half an hour. Deciding takes all week.",
               "body": "The cooking itself is not the problem. Plenty of people "
                       "cook well and do not mind doing it.\n\n"
                       "What wears you down is deciding, every day, without "
                       "repeating yourself, around a budget, around someone who "
                       "will not eat one thing, and around time you do not have. "
                       "That is the part we take off you.",
               "tags": "#Molokheya #MealPlanning #HomeCooking #EgyptianFood"},
    },
    # Buying to a plan rather than to a feeling. This is the shopping list as an
    # idea, without turning into a feature list.
    "waste": {
        "layout": "list",
        "ar": {"kicker": "السوق",
               "items": ["تخطط", "تكتب", "تشتري", "تطبخ", "مفيش زيادة"],
               "closer": "اللي بيترمي كان مدفوع فيه.",
               "body": "أغلب اللي بيترمي من المطبخ اتشتري من غير ما حد "
                       "يعرف هيتعمل بيه إيه.\n\n"
                       "لما الأسبوع يبقى متخطط، قايمة السوق بتطلع منه، "
                       "وبتشتري اللي هيتاكل بس. مفيش حاجة بتقعد في التلاجة "
                       "لحد ما ترمى.",
               "tags": "#ملوخية #قائمة_مشتريات #توفير #اكل_بيتي #أكل_مصري"},
        "en": {"kicker": "The market",
               "items": ["Plan", "Write", "Buy", "Cook", "Nothing spare"],
               "closer": "What gets thrown away was paid for.",
               "body": "Most of what gets thrown out of a kitchen was bought "
                       "without anyone knowing what it was for.\n\n"
                       "When the week is planned, the shopping list comes out of "
                       "it, and you buy only what will be eaten. Nothing sits in "
                       "the fridge until it has to go.",
               "tags": "#Molokheya #ShoppingList #BudgetCooking #HomeCooking"},
    },
}
