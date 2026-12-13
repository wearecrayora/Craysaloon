// The city finder on /salon-app: filters the city list as the owner types.
// Without this script every city is simply listed, so nothing depends on it.
(function () {
  var input = document.querySelector('[data-city-filter]');
  if (!input) return;
  var items = Array.prototype.slice.call(document.querySelectorAll('[data-city]'));
  var groups = Array.prototype.slice.call(document.querySelectorAll('[data-state]'));
  var count = document.querySelector('[data-city-count]');
  var none = document.querySelector('[data-city-none]');
  var initial = count ? count.textContent : '';
  var norm = function (s) { return s.toLowerCase().replace(/[^a-z0-9 ]/g, '').trim(); };

  function apply() {
    var q = norm(input.value);
    var shown = 0;
    items.forEach(function (li) {
      var hit = !q || li.getAttribute('data-city').indexOf(q) !== -1;
      li.hidden = !hit;
      if (hit && li.closest('[data-state]')) shown++;
    });
    groups.forEach(function (g) { g.hidden = !g.querySelector('[data-city]:not([hidden])'); });
    if (count) count.textContent = q ? shown + (shown === 1 ? ' city found.' : ' cities found.') : initial;
    if (none) none.hidden = !q || shown > 0;
  }

  input.addEventListener('input', apply);
  input.addEventListener('keydown', function (e) {
    if (e.key !== 'Enter') return;
    var first = document.querySelector('[data-state] [data-city]:not([hidden]) a');
    if (first) window.location.href = first.getAttribute('href');
  });
})();
