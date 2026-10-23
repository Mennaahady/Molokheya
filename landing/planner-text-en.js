/* English strings for landing/planner.js. The first paint is rendered in Python from
 * tools/landing_page/texts.py; test_pages.py fails if the two disagree. */
(function () {
  var T = {
    dishes: { koshari: 'Koshari', ful_medames: 'Ful Medames', taameya: "Ta'meya", om_ali: 'Om Ali', mahshi_wara2_enab: 'Grape Leaves', molokhia_chicken: 'Molokhia + Chicken', hawawshi: 'Hawawshi', bamia_lahma: 'Okra & Beef', fattah: 'Fattah', kofta_meshwiya: 'Grilled Kofta', basbousa: 'Basbousa' },
    days: ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
    allergies: { lactose: 'Lactose', milk: 'Milk', gluten: 'Gluten', wheat: 'Wheat', egg: 'Egg', peanuts: 'Peanuts', tree_nuts: 'Tree nuts', sesame: 'Sesame', soy: 'Soy', fish: 'Fish', shellfish: 'Shellfish' },
    diets: { vegetarian: 'Vegetarian', vegan: 'Vegan', no_red: 'No red meat', no_poultry: 'No poultry' },
    dietReason: { vegan: 'Not vegan', vegetarian: 'Not vegetarian', no_red: 'Has red meat', no_poultry: 'Has poultry' },
    kcal: 'kcal', g: 'g',
    count: function (n) { return n + (n === 1 ? ' dinner' : ' dinners'); },
    avg: function (x) { return 'Average ' + x + ' EGP per dinner'; },
    empty: 'The board is empty. Tap a dish.',
    contains: function (key) { return 'Contains ' + T.allergies[key].toLowerCase(); },
    errAge: 'Enter an age from 10 to 120.', errH: 'Enter a height from 100 to 250 cm.', errW: 'Enter a weight from 20 to 300 kg.',
    errUnder18: "Based on what you've told us, we recommend manual targets and a conversation with a qualified professional instead of an automatic calculation.",
    floor: function (n) { return 'This came out under ' + n + ' kcal, so the app raises it to that safe minimum.'; },
    fit: function (d, a) { return 'Your dinner share is about ' + d + ' kcal (30% of your day). This week averages ' + a + ' kcal per dinner.'; }
  };
  if (typeof module !== 'undefined' && module.exports) module.exports = T;
  else window.PLANNER_TEXT = T;
})();
