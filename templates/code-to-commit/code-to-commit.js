// Code to Commit: copy a command, show only files with findings, open what a link points to.
(function () {
  document.addEventListener('click', function (e) {
    var b = e.target.closest('button.copy');
    if (!b) return;
    navigator.clipboard.writeText(b.dataset.copy).then(function () {
      var was = b.textContent;
      b.textContent = 'Copied';
      setTimeout(function () { b.textContent = was; }, 1500);
    });
  });

  var only = document.getElementById('only-findings');
  if (only) only.addEventListener('change', function () {
    document.body.classList.toggle('only-findings', only.checked);
  });

  // a link to a file or a finding opens the <details> it sits in
  function reveal() {
    var id = decodeURIComponent(location.hash.slice(1));
    var el = id && document.getElementById(id);
    for (var d = el; d; d = d.parentElement) if (d.tagName === 'DETAILS') d.open = true;
    if (el) el.scrollIntoView({ block: 'start' });
  }
  window.addEventListener('hashchange', reveal);
  reveal();
})();
