// Prints the data fields of landing/planner-text-<lang>.js, and what its functions say for sample
// numbers, so test_pages.py can check the Python pre-render against the widget's own text.
const path = require('node:path');

const lang = process.argv[2];
const T = require(path.resolve(__dirname, '..', '..', 'landing', `planner-text-${lang}.js`));

const counts = {};
for (const n of [1, 2, 3, 5, 10, 11]) counts[n] = T.count(n);

console.log(JSON.stringify({
  dishes: T.dishes, days: T.days, allergies: T.allergies, diets: T.diets, kcal: T.kcal, g: T.g,
  count: counts, avg: T.avg('20.8'), fit: T.fit('565', '629'),
}));
