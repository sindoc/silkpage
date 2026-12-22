// people.js: give a person a picture without saving it anywhere first.
//
// On LinkedIn, right-click a photo and Copy Image; back here, press ⌘V. The picture goes
// to the person whose page this is, or, in a list, to the one whose LinkedIn link or face
// you clicked last. A picture dropped on a face works too, and so does an image address
// dropped from another tab (the hub fetches it). It is cut to a square and made small here,
// then kept by singine, on this machine only.
(() => {
  const portrait = document.querySelector('.portrait[data-person]');
  if (!portrait && !document.querySelector('.face[data-person]')) return;
  let armed = portrait ? { id: portrait.dataset.person, name: portrait.dataset.name } : null;

  // ── a quiet bar at the bottom: who the next picture is for, and what happened ──
  const bar = document.createElement('div');
  bar.className = 'picture-bar';
  bar.setAttribute('role', 'status');
  bar.hidden = true;
  document.body.append(bar);
  let quiet;
  function say(text, { stay = false, cancel = false } = {}) {
    clearTimeout(quiet);
    bar.replaceChildren(document.createTextNode(text));
    if (cancel) {
      const b = document.createElement('button');
      b.type = 'button';
      b.textContent = 'Cancel';
      b.addEventListener('click', () => { armed = null; mark(); bar.hidden = true; });
      bar.append(' ', b);
    }
    bar.hidden = false;
    if (!stay) quiet = setTimeout(() => { bar.hidden = true; }, 5000);
  }
  function mark() {
    for (const f of document.querySelectorAll('.face[data-person]')) f.classList.toggle('armed', !portrait && armed && f.dataset.person === armed.id);
  }
  function arm(id, name) {
    if (portrait) return;
    armed = { id, name };
    mark();
    say(`The next picture you paste (⌘V) goes to ${name}. On LinkedIn: right-click their photo, Copy Image.`, { stay: true, cancel: true });
  }

  document.addEventListener('click', (e) => {
    const link = e.target.closest('a[data-person]');
    const face = e.target.closest('.face[data-person]');
    if (link) arm(link.dataset.person, link.dataset.name);
    else if (face && !portrait) { e.preventDefault(); arm(face.dataset.person, face.dataset.name); }
  });

  // ── a picture, cut to a square of at most 400 pixels ──
  async function shrink(file) {
    const image = await createImageBitmap(file);
    const side = Math.min(image.width, image.height);
    const size = Math.min(400, side);
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = size;
    canvas.getContext('2d').drawImage(image, (image.width - side) / 2, (image.height - side) / 2, side, side, 0, 0, size, size);
    return new Promise((done, fail) => canvas.toBlob((b) => (b ? done(b) : fail(new Error('cannot read it'))), 'image/jpeg', 0.9));
  }

  async function give(who, what) {
    if (!who) return say('Click someone’s LinkedIn link or face first, then paste.');
    say(`Saving ${who.name}’s picture…`, { stay: true });
    try {
      const where = `/people/${who.id}/picture`;
      const headers = { Accept: 'application/json' };
      let body;
      if (what instanceof Blob) {
        body = await shrink(what).catch(() => what);
        headers['Content-Type'] = body.type || 'image/jpeg';
      } else {
        body = JSON.stringify(what);
        headers['Content-Type'] = 'application/json';
      }
      const answer = await fetch(where, { method: 'POST', headers, body });
      const out = await answer.json().catch(() => ({}));
      if (!answer.ok) throw new Error(out.error || `the hub answered ${answer.status}`);
      show(who.id, out.removed ? null : `${where}?v=${out.at}`);
      say(out.removed ? `${who.name}’s picture is gone.` : `Saved ${who.name}’s picture.`);
      if (!portrait) { armed = null; mark(); }
    } catch (err) {
      say(`Not saved: ${err.message}`, { stay: true });
    }
  }

  function show(id, src) {
    for (const face of document.querySelectorAll(`.face[data-person="${CSS.escape(id)}"]`)) {
      const size = face.closest('.portrait') ? 160 : 32;
      if (src) {
        const img = document.createElement('img');
        img.src = src; img.alt = ''; img.width = img.height = size;
        face.replaceChildren(img);
      } else {
        const span = document.createElement('span');
        span.className = 'initials';
        span.setAttribute('aria-hidden', 'true');
        const words = face.dataset.name.split(/\s+/);
        span.textContent = (words[0] || '').slice(0, 1) + (words[1] || '').slice(0, 1);
        face.replaceChildren(span);
      }
    }
    const remove = portrait && portrait.querySelector('.remove-picture');
    if (remove) remove.hidden = !src;
  }

  const typing = (t) => t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName)) && t.type !== 'file';
  document.addEventListener('paste', (e) => {
    if (typing(e.target)) return;
    const items = [...(e.clipboardData ? e.clipboardData.items : [])];
    const picture = items.find((i) => i.kind === 'file' && i.type.startsWith('image/'));
    if (picture) { e.preventDefault(); return give(armed, picture.getAsFile()); }
    const text = (e.clipboardData.getData('text/plain') || '').trim();
    if (/^https:\/\/\S+$/.test(text)) { e.preventDefault(); give(armed, { url: text }); }
  });

  // ── dropping on a face, or anywhere on a person's portrait ──
  const target = (e) => e.target.closest('.portrait[data-person], .face[data-person]');
  document.addEventListener('dragover', (e) => { const t = target(e); if (t) { e.preventDefault(); t.classList.add('over'); } });
  document.addEventListener('dragleave', (e) => { const t = target(e); if (t) t.classList.remove('over'); });
  document.addEventListener('drop', (e) => {
    const t = target(e);
    if (!t) return;
    e.preventDefault();
    t.classList.remove('over');
    const who = { id: t.dataset.person, name: t.dataset.name };
    const file = [...e.dataTransfer.files].find((f) => f.type.startsWith('image/'));
    if (file) return give(who, file);
    const html = e.dataTransfer.getData('text/html');
    const src = (html.match(/<img[^>]+src="(https:[^"]+)"/i) || [])[1];
    const url = src || (e.dataTransfer.getData('text/uri-list') || '').split('\n').find((l) => l.startsWith('https:'));
    if (url) give(who, { url: url.replace(/&amp;/g, '&') });
    else say('Drop the picture itself, or an image from another tab.');
  });

  if (portrait) {
    const input = portrait.querySelector('input[type=file]');
    if (input) input.addEventListener('change', () => { if (input.files[0]) give(armed, input.files[0]); input.value = ''; });
    const remove = portrait.querySelector('.remove-picture');
    if (remove) remove.addEventListener('click', () => give(armed, { remove: true }));
  }
})();
