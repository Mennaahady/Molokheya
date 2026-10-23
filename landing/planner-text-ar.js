/* Arabic strings for landing/planner.js. Profile-card wording follows app/lib/l10n/app_ar.arb so the
 * demo and the app say the same thing. The first paint is rendered in Python from
 * tools/landing_page/texts.py; test_pages.py fails if the two disagree. */
(function () {
  var T = {
    dishes: { koshari: 'كشري', ful_medames: 'فول مدمس', taameya: 'طعمية', om_ali: 'أم علي', mahshi_wara2_enab: 'محشي ورق عنب', molokhia_chicken: 'ملوخية بالفراخ', hawawshi: 'حواوشي', bamia_lahma: 'بامية باللحمة', fattah: 'فتة', kofta_meshwiya: 'كفتة مشوية', basbousa: 'بسبوسة' },
    days: ['السبت', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'],
    allergies: { lactose: 'عدم تحمل اللاكتوز', milk: 'حساسية الحليب', gluten: 'تجنب الجلوتين', wheat: 'حساسية القمح', egg: 'حساسية البيض', peanuts: 'حساسية الفول السوداني', tree_nuts: 'حساسية المكسرات', sesame: 'حساسية السمسم', soy: 'حساسية الصويا', fish: 'حساسية السمك', shellfish: 'حساسية المحار' },
    nouns: { lactose: 'لاكتوز', milk: 'حليب', gluten: 'جلوتين', wheat: 'قمح', egg: 'بيض', peanuts: 'فول سوداني', tree_nuts: 'مكسرات', sesame: 'سمسم', soy: 'صويا', fish: 'سمك', shellfish: 'محار' },
    diets: { vegetarian: 'نباتي', vegan: 'نباتي صرف', no_red: 'بدون لحوم حمراء', no_poultry: 'بدون دواجن' },
    dietReason: { vegan: 'مش نباتي صرف', vegetarian: 'مش نباتي', no_red: 'فيه لحوم حمراء', no_poultry: 'فيه دواجن' },
    kcal: 'كالوري', g: 'جم',
    count: function (n) { return n === 1 ? 'وجبة واحدة' : n === 2 ? 'وجبتين' : n <= 10 ? n + ' وجبات' : n + ' وجبة'; },
    avg: function (x) { return 'المتوسط ' + x + ' جنيه للوجبة'; },
    empty: 'السبورة فاضية. اختار أكلة.',
    contains: function (key) { return 'فيه ' + T.nouns[key]; },
    errAge: 'اكتب سن من 10 لـ120.', errH: 'اكتب طول من 100 لـ250 سم.', errW: 'اكتب وزن من 20 لـ300 كجم.',
    errUnder18: 'بناءً على اللي قولته لنا، ننصحك تستخدم أهداف يدوية وتستشير مختص مؤهل بدل الحساب التلقائي.',
    floor: function (n) { return 'الناتج طلع أقل من ' + n + ' كالوري، فالتطبيق بيرفعه للحد الأدنى الآمن.'; },
    fit: function (d, a) { return 'نصيبك من العشا حوالي ' + d + ' كالوري (30% من يومك). متوسط الأسبوع ده ' + a + ' كالوري للوجبة.'; }
  };
  if (typeof module !== 'undefined' && module.exports) module.exports = T;
  else window.PLANNER_TEXT = T;
})();
