// Prints the default profile card and weekly board as JSON, computed by landing/calc.js,
// so the pre-rendered first paint in build_pages.py comes from the same code the widget runs.
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const root = path.resolve(__dirname, '..', '..');
const calc = require(path.join(root, 'landing', 'calc.js'));
const sandbox = { window: {} };
vm.runInNewContext(fs.readFileSync(path.join(root, 'landing', 'assets', 'planner-data.js'), 'utf8'), sandbox);

const t = calc.calculateTarget(calc.DEFAULT_PROFILE);
const board = calc.summarizeBoard(sandbox.window.PLANNER_DATA, calc.DEFAULT_PICKED, t.final);
console.log(JSON.stringify({
  target: { rmr: t.rmr, tdee: t.tdee, adj: t.adj, final: t.final, proteinG: t.proteinG, carbsG: t.carbsG, fatG: t.fatG },
  picked: calc.DEFAULT_PICKED,
  board,
}));
