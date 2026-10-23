const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const ROOT = path.resolve(__dirname, '..', '..', '..');
const calc = require(path.join(ROOT, 'landing', 'calc.js'));

const sandbox = { window: {} };
vm.runInNewContext(fs.readFileSync(path.join(ROOT, 'landing', 'assets', 'planner-data.js'), 'utf8'), sandbox);
const DISHES = sandbox.window.PLANNER_DATA;
const dish = (id) => DISHES.find((d) => d.id === id);

const base = { sex: 'f', age: 30, heightCm: 165, weightKg: 65, activity: 'light', goal: 'keep' };
const smallBody = { sex: 'f', age: 40, heightCm: 150, weightKg: 45, activity: 'sedentary', goal: 'lose' };

test('default card gives 1884 kcal, 118 g protein, 212 g carbs, 63 g fat', () => {
  const r = calc.calculateTarget(base);
  assert.equal(r.ok, true);
  assert.equal(Math.round(r.final), 1884);
  assert.equal(Math.round(r.proteinG), 118);
  assert.equal(Math.round(r.carbsG), 212);
  assert.equal(Math.round(r.fatG), 63);
  assert.equal(r.below, false);
});

test('DEFAULT_PROFILE is the default card', () => {
  assert.deepEqual(calc.DEFAULT_PROFILE, base);
});

test('male default gives 2112 kcal', () => {
  assert.equal(Math.round(calc.calculateTarget({ ...base, sex: 'm' }).final), 2112);
});

test('lose is 400 below and gain 300 above the default', () => {
  assert.equal(Math.round(calc.calculateTarget({ ...base, goal: 'lose' }).final), 1484);
  assert.equal(Math.round(calc.calculateTarget({ ...base, goal: 'gain' }).final), 2184);
  assert.equal(calc.calculateTarget({ ...base, goal: 'lose' }).adj, -400);
});

test('female result under 1200 is raised to the floor', () => {
  const r = calc.calculateTarget(smallBody);
  assert.equal(r.below, true);
  assert.equal(r.floor, 1200);
  assert.equal(r.final, 1200);
  assert.ok(r.raw < 1200);
});

test('male result under 1500 is raised to the floor', () => {
  const r = calc.calculateTarget({ ...smallBody, sex: 'm' });
  assert.equal(r.below, true);
  assert.equal(r.final, 1500);
});

test('limits are checked in order age, height, weight, and the edges are accepted', () => {
  for (const age of [9, 121, 30.5]) {
    assert.deepEqual(calc.calculateTarget({ ...base, age }), { ok: false, field: 'age' }, `age ${age}`);
  }
  for (const heightCm of [99, 251]) {
    assert.deepEqual(calc.calculateTarget({ ...base, heightCm }), { ok: false, field: 'height' }, `height ${heightCm}`);
  }
  for (const weightKg of [19, 301]) {
    assert.deepEqual(calc.calculateTarget({ ...base, weightKg }), { ok: false, field: 'weight' }, `weight ${weightKg}`);
  }
  assert.equal(calc.calculateTarget({ ...base, age: 99, heightCm: 99, weightKg: 99 }).field, 'height');
  assert.equal(calc.calculateTarget({ ...base, age: 9, heightCm: 99, weightKg: 19 }).field, 'age');
  for (const edge of [{ age: 18 }, { age: 120 }, { heightCm: 100 }, { heightCm: 250 }, { weightKg: 20 }, { weightKg: 300 }]) {
    assert.equal(calc.calculateTarget({ ...base, ...edge }).ok, true, JSON.stringify(edge));
  }
});

test('under 18 is refused for every goal, as the app does, with its own reason', () => {
  for (const age of [10, 17]) {
    for (const goal of ['lose', 'keep', 'gain']) {
      assert.deepEqual(calc.calculateTarget({ ...base, age, goal }), { ok: false, field: 'age', reason: 'under18' }, `age ${age} ${goal}`);
    }
  }
  assert.equal(calc.calculateTarget({ ...base, age: 18 }).ok, true);
  assert.deepEqual(calc.calculateTarget({ ...base, age: 9 }), { ok: false, field: 'age' }, 'below the form limit is a plain age error');
});

test('blank, NaN and missing values are rejected for the field they are in', () => {
  for (const bad of [NaN, undefined, null, '', 'abc', Infinity]) {
    assert.deepEqual(calc.calculateTarget({ ...base, age: bad }), { ok: false, field: 'age' }, `age ${bad}`);
    assert.deepEqual(calc.calculateTarget({ ...base, heightCm: bad }), { ok: false, field: 'height' }, `height ${bad}`);
    assert.deepEqual(calc.calculateTarget({ ...base, weightKg: bad }), { ok: false, field: 'weight' }, `weight ${bad}`);
  }
});

test('blockReason: allergies, in key order, then diets', () => {
  const prefs = (allergies = {}, diets = {}) => ({ allergies, diets });
  assert.deepEqual(calc.blockReason(dish('om_ali'), prefs({ lactose: true, milk: true })), { kind: 'allergy', key: 'lactose' });
  assert.deepEqual(calc.blockReason(dish('om_ali'), prefs({ milk: true })), { kind: 'allergy', key: 'milk' });
  assert.deepEqual(calc.blockReason(dish('om_ali'), prefs({}, { vegan: true })), { kind: 'diet', key: 'vegan' });
  assert.equal(calc.blockReason(dish('koshari'), prefs({}, { vegan: true })), null);
  assert.deepEqual(calc.blockReason(dish('molokhia_chicken'), prefs({}, { vegetarian: true })), { kind: 'diet', key: 'vegetarian' });
  assert.deepEqual(calc.blockReason(dish('fattah'), prefs({}, { no_red: true })), { kind: 'diet', key: 'no_red' });
  assert.deepEqual(calc.blockReason(dish('molokhia_chicken'), prefs({}, { no_poultry: true })), { kind: 'diet', key: 'no_poultry' });
  assert.equal(calc.blockReason(dish('koshari'), prefs()), null);
  assert.equal(calc.blockReason(dish('koshari'), prefs({ peanuts: false }, { vegan: false })), null);
});

test('summarizeBoard on the default board: 5 dinners, 104 EGP, 629 kcal average', () => {
  const target = calc.calculateTarget(calc.DEFAULT_PROFILE).final;
  const s = calc.summarizeBoard(DISHES, calc.DEFAULT_PICKED, target);
  assert.equal(s.count, 5);
  assert.equal(s.totalEgp, 104);
  assert.equal(s.avgEgp, 20.8);
  assert.equal(Math.round(s.avgKcal), 629);
  assert.ok(Math.abs(s.dinnerKcal - target * 0.3) < 1e-9);
});

test('summarizeBoard on an empty board, with and without a target', () => {
  assert.deepEqual(calc.summarizeBoard(DISHES, [], 1884), { count: 0, totalEgp: 0, avgEgp: null, avgKcal: null, dinnerKcal: 1884 * 0.3 });
  assert.equal(calc.summarizeBoard(DISHES, ['koshari'], null).dinnerKcal, null);
});

test('constants the page depends on', () => {
  assert.equal(calc.MAX_DINNERS, 7);
  assert.deepEqual(calc.DEFAULT_PICKED, ['koshari', 'ful_medames', 'taameya', 'om_ali', 'molokhia_chicken']);
  assert.deepEqual(calc.ALLERGY_KEYS, ['lactose', 'milk', 'gluten', 'wheat', 'egg', 'peanuts', 'tree_nuts', 'sesame', 'soy', 'fish', 'shellfish']);
  assert.deepEqual(calc.DIET_KEYS, ['vegetarian', 'vegan', 'no_red', 'no_poultry']);
});
