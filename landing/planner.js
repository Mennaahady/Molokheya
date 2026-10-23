/* Molokheya landing: the profile card, preferences and weekly board.
 *
 * Enhances the markup that tools/landing_page/build_pages.py already rendered
 * (default card, five-dish board, tray tiles, chips), so the page reads fine
 * before this runs and still does if it never does. All the maths is in
 * calc.js; this file only reads inputs, writes text and handles clicks.
 * Wording comes from planner-text-<lang>.js.
 *
 * If calc.js, the text file or planner-data.js failed to load, it returns
 * without touching the page and the pre-rendered default stays.
 */
(function () {
  var Calc = window.MolokheyaCalc, T = window.PLANNER_TEXT, DISHES = window.PLANNER_DATA;
  var firstTile = document.querySelector('#tray .tile img');
  if (!Calc || !T || !DISHES || !firstTile) return;

  var LRI = '⁦', PDI = '⁩'; // keep a signed number's "+" on the correct side in right-to-left text
  var base = firstTile.getAttribute('src').replace(/assets\/anime\/[^/]+$/, '');
  var picked = Calc.DEFAULT_PICKED.slice();
  var prefs = { allergies: {}, diets: {} };
  var target = null; // the last good daily target, kept when a field is invalid

  function $(id) { return document.getElementById(id); }
  function dish(id) { return DISHES.filter(function (d) { return d.id === id; })[0]; }
  function num(x) { return Math.round(x).toLocaleString('en-US'); }
  function reasonText(r) { return r.kind === 'allergy' ? T.contains(r.key) : T.dietReason[r.key]; }
  function checked(name) { return document.querySelector('input[name="' + name + '"]:checked').value; }

  /* ---- profile ---- */
  function renderProfile() {
    var r = Calc.calculateTarget({
      sex: checked('sex'), goal: checked('goal'), activity: $('activity').value,
      age: Number($('age').value), heightCm: Number($('height').value), weightKg: Number($('weight').value)
    });
    if (!r.ok) {
      $('perr').textContent = r.reason === 'under18' ? T.errUnder18 : { age: T.errAge, height: T.errH, weight: T.errW }[r.field];
      return;
    }
    $('perr').textContent = '';
    target = r.final;
    $('kcal').textContent = num(r.final);
    $('rest').textContent = num(r.rmr) + ' ' + T.kcal;
    $('act').textContent = num(r.tdee) + ' ' + T.kcal;
    $('adj').textContent = LRI + (r.adj >= 0 ? '+' : '') + r.adj + PDI + ' ' + T.kcal;
    $('final').textContent = num(r.final) + ' ' + T.kcal;
    $('gP').textContent = num(r.proteinG) + ' ' + T.g;
    $('gC').textContent = num(r.carbsG) + ' ' + T.g;
    $('gF').textContent = num(r.fatG) + ' ' + T.g;
    var floor = $('floor');
    floor.hidden = !r.below;
    floor.textContent = r.below ? T.floor(num(r.floor)) : '';
    renderBoard();
  }

  /* ---- board and tray ---- */
  function renderBoard() {
    picked = picked.filter(function (id) { return !Calc.blockReason(dish(id), prefs); });
    var rows = $('rows');
    rows.textContent = '';
    if (!picked.length) {
      var empty = document.createElement('li');
      empty.className = 'empty';
      empty.textContent = T.empty;
      rows.appendChild(empty);
    }
    picked.forEach(function (id, i) {
      var d = dish(id), li = document.createElement('li');
      li.className = 'row';
      li.innerHTML = '<span class="day"></span><img alt="" width="38" height="38"><span class="nm"><span></span><i></i></span><span class="kc"></span><span class="pr"></span>';
      li.querySelector('.day').textContent = T.days[i];
      li.querySelector('img').src = base + 'assets/anime/' + id + '-360.jpg';
      li.querySelector('.nm span').textContent = T.dishes[id];
      li.querySelector('.kc').textContent = d.kcal + ' ' + T.kcal;
      li.querySelector('.pr').textContent = d.cost;
      rows.appendChild(li);
    });

    var s = Calc.summarizeBoard(DISHES, picked, target);
    $('count').textContent = T.count(s.count);
    $('total').textContent = s.totalEgp;
    $('avg').textContent = s.count ? T.avg(s.avgEgp.toFixed(1)) : '';
    $('fit').textContent = s.count && s.dinnerKcal != null ? T.fit(num(s.dinnerKcal), num(s.avgKcal)) : '';

    Array.prototype.forEach.call($('tray').children, function (tile) {
      var id = tile.dataset.id, reason = Calc.blockReason(dish(id), prefs), why = tile.querySelector('.why');
      tile.classList.toggle('blocked', !!reason);
      // aria-disabled, not disabled: a ruled-out tile stays in the tab order so its reason can be read.
      tile.setAttribute('aria-disabled', reason ? 'true' : 'false');
      why.hidden = !reason;
      why.textContent = reason ? reasonText(reason) : '';
      tile.setAttribute('aria-pressed', picked.indexOf(id) > -1 ? 'true' : 'false');
    });
  }

  Array.prototype.forEach.call($('tray').children, function (tile) {
    tile.addEventListener('click', function () {
      if (tile.getAttribute('aria-disabled') === 'true') return;
      var id = tile.dataset.id, i = picked.indexOf(id);
      if (i > -1) picked.splice(i, 1);
      else if (picked.length < Calc.MAX_DINNERS) picked.push(id);
      renderBoard();
    });
  });

  /* ---- preferences ---- */
  function bindChips(containerId, store) {
    Array.prototype.forEach.call($(containerId).children, function (chip) {
      chip.addEventListener('click', function () {
        var key = chip.dataset.key;
        store[key] = !store[key];
        chip.setAttribute('aria-pressed', store[key] ? 'true' : 'false');
        renderBoard();
      });
    });
  }
  bindChips('allergies', prefs.allergies);
  bindChips('diets', prefs.diets);

  $('pform').addEventListener('input', renderProfile);
  $('pform').addEventListener('change', renderProfile);
  renderProfile();
})();
