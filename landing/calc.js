/* Molokheya landing calculator: the profile formula, preference rules and board maths.
 *
 * Pure functions with no DOM access, so the browser (landing/planner.js), the
 * page generator (tools/landing_page/render_defaults.js) and the tests all run
 * the same code. Sets window.MolokheyaCalc in a browser and module.exports in
 * Node.
 *
 * Every number below is copied from app/lib/core/nutrition/nutrition_constants.dart
 * and nutrition_calculation_service.dart, so the demo gives the app's own answer.
 * tools/landing_page/test/parity.test.js fails if the two drift apart.
 */
(function (root, factory) {
  var api = factory();
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.MolokheyaCalc = api;
})(typeof window !== 'undefined' ? window : this, function () {
  var CONSTANTS = {
    activityFactors: { sedentary: 1.2, light: 1.375, moderate: 1.55, very: 1.725, extreme: 1.9 },
    goalKcal: { lose: -400, keep: 0, gain: 300 },
    floor: { f: 1200, m: 1500 },
    macroPercent: { protein: 0.25, fat: 0.30, carbs: 0.45 },
    kcalPerGram: { protein: 4, carbs: 4, fat: 9 },
    dinnerShare: 0.30,
    limits: { age: [10, 120], heightCm: [100, 250], weightKg: [20, 300] }
  };

  var ALLERGY_KEYS = ['lactose', 'milk', 'gluten', 'wheat', 'egg', 'peanuts', 'tree_nuts', 'sesame', 'soy', 'fish', 'shellfish'];
  var DIET_KEYS = ['vegetarian', 'vegan', 'no_red', 'no_poultry'];
  var MAX_DINNERS = 7;
  var DEFAULT_PROFILE = { sex: 'f', age: 30, heightCm: 165, weightKg: 65, activity: 'light', goal: 'keep' };
  var DEFAULT_PICKED = ['koshari', 'ful_medames', 'taameya', 'om_ali', 'molokhia_chicken'];

  function inRange(value, limits) {
    return typeof value === 'number' && isFinite(value) && value >= limits[0] && value <= limits[1];
  }

  function calculateTarget(profile) {
    var L = CONSTANTS.limits;
    if (!inRange(profile.age, L.age) || !Number.isInteger(profile.age)) return { ok: false, field: 'age' };
    // The app refuses automatic goal-based calculation under 18 (shouldBlockAutomaticGoalCalculation), so the demo does too.
    if (profile.age < 18) return { ok: false, field: 'age', reason: 'under18' };
    if (!inRange(profile.heightCm, L.heightCm)) return { ok: false, field: 'height' };
    if (!inRange(profile.weightKg, L.weightKg)) return { ok: false, field: 'weight' };

    // Mifflin-St Jeor: the same formula for both sexes except the last term.
    var rmr = 10 * profile.weightKg + 6.25 * profile.heightCm - 5 * profile.age + (profile.sex === 'm' ? 5 : -161);
    var tdee = rmr * CONSTANTS.activityFactors[profile.activity];
    var adj = CONSTANTS.goalKcal[profile.goal];
    var raw = tdee + adj;
    var floor = CONSTANTS.floor[profile.sex === 'm' ? 'm' : 'f'];
    var final = Math.max(raw, floor);
    var P = CONSTANTS.macroPercent, G = CONSTANTS.kcalPerGram;
    return {
      ok: true, rmr: rmr, tdee: tdee, adj: adj, raw: raw, floor: floor, below: raw < floor, final: final,
      proteinG: final * P.protein / G.protein,
      carbsG: final * P.carbs / G.carbs,
      fatG: final * P.fat / G.fat
    };
  }

  function has(dish, tag) { return dish.tags.indexOf(tag) > -1; }

  function blockReason(dish, prefs) {
    var allergies = prefs.allergies || {}, diets = prefs.diets || {};
    for (var i = 0; i < ALLERGY_KEYS.length; i++) {
      var key = ALLERGY_KEYS[i];
      if (allergies[key] && has(dish, key)) return { kind: 'allergy', key: key };
    }
    if (diets.vegan && !has(dish, 'vegan')) return { kind: 'diet', key: 'vegan' };
    if (diets.vegetarian && !has(dish, 'vegetarian')) return { kind: 'diet', key: 'vegetarian' };
    if (diets.no_red && has(dish, 'red_meat')) return { kind: 'diet', key: 'no_red' };
    if (diets.no_poultry && has(dish, 'poultry')) return { kind: 'diet', key: 'no_poultry' };
    return null;
  }

  function summarizeBoard(dishes, pickedIds, targetKcal) {
    var picked = pickedIds.map(function (id) {
      return dishes.filter(function (d) { return d.id === id; })[0];
    }).filter(Boolean);
    var totalEgp = 0, totalKcal = 0;
    picked.forEach(function (d) { totalEgp += d.cost; totalKcal += d.kcal; });
    var n = picked.length;
    return {
      count: n,
      totalEgp: totalEgp,
      avgEgp: n ? totalEgp / n : null,
      avgKcal: n ? totalKcal / n : null,
      dinnerKcal: targetKcal == null ? null : targetKcal * CONSTANTS.dinnerShare
    };
  }

  return {
    CONSTANTS: CONSTANTS, ALLERGY_KEYS: ALLERGY_KEYS, DIET_KEYS: DIET_KEYS, MAX_DINNERS: MAX_DINNERS,
    DEFAULT_PROFILE: DEFAULT_PROFILE, DEFAULT_PICKED: DEFAULT_PICKED,
    calculateTarget: calculateTarget, blockReason: blockReason, summarizeBoard: summarizeBoard
  };
});
