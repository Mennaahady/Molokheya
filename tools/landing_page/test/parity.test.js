// Fails when app/lib/core/nutrition/nutrition_constants.dart changes and landing/calc.js does not follow.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const ROOT = path.resolve(__dirname, '..', '..', '..');
const { CONSTANTS } = require(path.join(ROOT, 'landing', 'calc.js'));
const dart = fs.readFileSync(path.join(ROOT, 'app', 'lib', 'core', 'nutrition', 'nutrition_constants.dart'), 'utf8');

function dartNumber(pattern) {
  const m = dart.match(pattern);
  assert.ok(m, `not found in nutrition_constants.dart: ${pattern}`);
  return Number(m[1]);
}
const named = (name) => dartNumber(new RegExp(`${name}\\s*=\\s*(-?[0-9.]+)\\s*;`));

test('activity factors match the app', () => {
  const dartKey = { sedentary: 'sedentary', lightlyActive: 'light', moderatelyActive: 'moderate', veryActive: 'very', extremelyActive: 'extreme' };
  for (const [dartName, jsKey] of Object.entries(dartKey)) {
    assert.equal(CONSTANTS.activityFactors[jsKey], dartNumber(new RegExp(`ActivityLevel\\.${dartName}:\\s*(-?[0-9.]+)`)), jsKey);
  }
});

test('goal adjustments match the app', () => {
  assert.equal(CONSTANTS.goalKcal.lose, named('loseGraduallyAdjustmentKcal'));
  assert.equal(CONSTANTS.goalKcal.gain, named('gainGraduallyAdjustmentKcal'));
  assert.equal(CONSTANTS.goalKcal.keep, 0);
});

test('safety floors match the app', () => {
  assert.equal(CONSTANTS.floor.f, named('minimumSafeCaloriesFemale'));
  assert.equal(CONSTANTS.floor.m, named('minimumSafeCaloriesMale'));
});

test('macro split and energy per gram match the app', () => {
  assert.equal(CONSTANTS.macroPercent.protein, named('defaultProteinCaloriePercent'));
  assert.equal(CONSTANTS.macroPercent.fat, named('defaultFatCaloriePercent'));
  assert.equal(CONSTANTS.macroPercent.carbs, named('defaultCarbCaloriePercent'));
  assert.equal(CONSTANTS.kcalPerGram.protein, named('kcalPerGramProtein'));
  assert.equal(CONSTANTS.kcalPerGram.carbs, named('kcalPerGramCarb'));
  assert.equal(CONSTANTS.kcalPerGram.fat, named('kcalPerGramFat'));
});

test('dinner share matches the app', () => {
  assert.equal(CONSTANTS.dinnerShare, dartNumber(/'dinner':\s*([0-9.]+)/));
});

test('profile input limits match the app', () => {
  assert.deepEqual(CONSTANTS.limits.age, [named('profileMinAge'), named('profileMaxAge')]);
  assert.deepEqual(CONSTANTS.limits.heightCm, [named('profileMinHeightCm'), named('profileMaxHeightCm')]);
  assert.deepEqual(CONSTANTS.limits.weightKg, [named('profileMinWeightKg'), named('profileMaxWeightKg')]);
});
