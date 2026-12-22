// An action takes a few seconds: show which one is running, and send it once.
for (const form of document.forms) {
  form.addEventListener('submit', (event) => {
    if (form.classList.contains('busy')) return event.preventDefault();
    form.classList.add('busy');
    event.submitter.textContent = 'Working…';
  });
}
// Coming back with the Back button restores the page as it was left.
addEventListener('pageshow', (event) => { if (event.persisted) location.reload(); });
// A week wider than the screen opens at today.
const today = document.querySelector('.week thead .now');
if (today) {
  const box = today.closest('.scroll');
  if (box.scrollWidth > box.clientWidth) box.scrollLeft = today.offsetLeft - 60;
}
