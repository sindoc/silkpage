// Select a step: highlight everything it rests on and everything built on it.
(function () {
  var box = document.getElementById('lineage');
  var steps = {};
  box.querySelectorAll('button').forEach(function (b) {
    steps[b.dataset.step] = { el: b, up: b.dataset.rests.split(' ').filter(Boolean), down: [] };
  });
  Object.keys(steps).forEach(function (id) {
    steps[id].up.forEach(function (p) { steps[p].down.push(id); });
  });
  function walk(id, dir, seen) {
    if (seen[id]) return;
    seen[id] = true;
    steps[id][dir].forEach(function (n) { walk(n, dir, seen); });
  }
  box.addEventListener('click', function (e) {
    var b = e.target.closest('button');
    if (!b) return;
    var clear = b.getAttribute('aria-pressed') === 'true', up = {}, down = {};
    if (!clear) { walk(b.dataset.step, 'up', up); walk(b.dataset.step, 'down', down); }
    box.classList.toggle('tracing', !clear);
    Object.keys(steps).forEach(function (id) {
      var s = steps[id].el;
      s.classList.toggle('on', !!(up[id] || down[id]));
      s.setAttribute('aria-pressed', String(!clear && s === b));
    });
    // Open the checks behind the selected step.
    document.querySelectorAll('details[id]').forEach(function (d) { d.open = !!up[d.id]; });
  });
})();
