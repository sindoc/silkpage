// time.js: the year on three discs. Gregorian on top, Jalali in the middle, Hijri below.
//
// Each disc is a ring of months around the same year, a day being the same angle on
// every disc. Two motions, as with a tesseract turning: the discs tilt apart into
// layers or lie flat as one wheel, and they twist, from each calendar starting its
// year at twelve o'clock to the days lined up one above the other. Threads join the
// same day on all three discs, so a month on one shows where it falls on the others.
// Plain SVG and a hand-made perspective; the data is in the page (time.xsl).
(() => {
  const root = document.getElementById('discs');
  if (!root) return;
  const svg = root.querySelector('.discs-view');
  const NS = 'http://www.w3.org/2000/svg';
  const DAYS = +root.dataset.days;
  const TODAY = root.dataset.today === '' ? null : +root.dataset.today;
  const FIRST = new Date(root.dataset.first + 'T12:00:00Z');
  const JYEAR = root.dataset.year;
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const fa = (n) => String(n).replace(/\d/g, (d) => '۰۱۲۳۴۵۶۷۸۹'[d]);
  const TAU = Math.PI * 2;
  const D = 1400;                                   // the eye's distance, for perspective

  const DISCS = [                                   // drawn from the lowest up
    { cal: 'hijri', title: 'قمری', r1: 182, r2: 236, z: -110, fa: true },
    { cal: 'jalali', title: 'جلالی', r1: 244, r2: 298, z: 0, fa: true },
    { cal: 'gregorian', title: 'Gregorian', r1: 306, r2: 350, z: 110 },
  ];
  const byCal = Object.fromEntries(DISCS.map((d) => [d.cal, d]));
  for (const d of DISCS) d.months = [];
  const occasions = [];
  for (const li of root.querySelectorAll('.discs-data li')) {
    const x = { ...li.dataset, from: +li.dataset.from, days: +li.dataset.days || 1, day1: +li.dataset.day1 || 1 };
    if (li.dataset.occasion) occasions.push(x);
    else if (byCal[x.cal]) byCal[x.cal].months.push(x);
  }
  // where each calendar's own year begins, in days since Nowruz
  const own = {
    jalali: 0,
    gregorian: (byCal.gregorian.months.find((m) => m.name === 'January') || { from: 0 }).from,
    hijri: (byCal.hijri.months.find((m) => m.name === 'Muharram' && m.day1 === 1) || { from: 0 }).from,
  };

  // ── what a day is called on each disc ──
  const gDate = (t, year = true) => {
    const d = new Date(FIRST.getTime() + t * 864e5);
    return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'long', ...(year ? { year: 'numeric' } : {}), timeZone: 'UTC' });
  };
  const inMonth = (cal, t) => byCal[cal].months.find((m) => t >= m.from && t < m.from + m.days);
  const jDate = (t) => { const m = inMonth('jalali', t); return m ? `${fa(t - m.from + 1)} ${m.fa}` : ''; };
  const hDate = (t) => { const m = inMonth('hijri', t); return m ? `${fa(t - m.from + m.day1)} ${m.fa}` : ''; };

  // ── the view: tilt, turn, spread and twist, eased towards their targets ──
  const view = { tilt: 0.9, turn: 0, spread: 1, twist: 1 };
  const goal = { ...view };
  const modes = { layers: { tilt: 0.9, spread: 1 }, flat: { tilt: 0, spread: 0 } };
  let selected = null;                              // {cal, from, days, label}

  const angle = (disc, t) => TAU * (t - own[disc.cal] * (1 - view.twist)) / DAYS;
  function project(r, a, z) {
    const x = r * Math.sin(a), y = -r * Math.cos(a);
    const ct = Math.cos(view.turn), st = Math.sin(view.turn);
    const x1 = x * ct - y * st, y1 = x * st + y * ct;
    const ca = Math.cos(view.tilt), sa = Math.sin(view.tilt);
    const zz = z * view.spread;
    const y2 = y1 * ca - zz * sa, z2 = y1 * sa + zz * ca;
    const s = D / (D - z2);
    return [x1 * s, y2 * s, s];
  }
  const P = (disc, r, t) => project(r, angle(disc, t), disc.z);

  function arc(disc, t0, t1, r1, r2) {               // a band from day t0 to day t1
    const n = Math.max(2, Math.ceil((t1 - t0) / 2));
    const out = [], back = [];
    for (let i = 0; i <= n; i++) {
      const t = t0 + (t1 - t0) * i / n;
      const [x, y] = P(disc, r2, t); out.push(`${x.toFixed(1)},${y.toFixed(1)}`);
      const [u, v] = P(disc, r1, t); back.unshift(`${u.toFixed(1)},${v.toFixed(1)}`);
    }
    return `M${out.join('L')}L${back.join('L')}Z`;
  }

  // ── the elements, made once and moved on every frame ──
  const el = (tag, attrs = {}, parent = svg) => {
    const e = document.createElementNS(NS, tag);
    for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
    parent.appendChild(e);
    return e;
  };
  const layers = {};
  const threadsBelow = el('g', { class: 'threads' });
  for (const disc of DISCS) {
    const g = layers[disc.cal] = el('g', { class: `disc disc-${disc.cal}` });
    disc.base = el('path', { class: 'base' }, g);
    disc.bands = disc.months.map((m, i) => {
      const band = el('path', { class: `band ${i % 2 ? 'odd' : 'even'}`, tabindex: '-1' }, g);
      const title = el('title', {}, band);
      const span = `${gDate(m.from, false)} to ${gDate(m.from + m.days - 1)}`;
      title.textContent = disc.cal === 'jalali' ? `${m.fa} ${fa(JYEAR)}` : disc.cal === 'hijri' ? `${m.fa} ${fa(m.year)}` : `${m.name} ${m.year || ''}`;
      band.addEventListener('click', () => choose(disc.cal, m));
      band.addEventListener('mouseenter', () => { if (!selected || selected.hover) choose(disc.cal, m, true); });
      return band;
    });
    disc.labels = disc.months.map((m) => {
      const t = el('text', { class: disc.fa ? 'label fa' : 'label' }, g);
      t.textContent = disc.cal === 'gregorian' ? m.name.slice(0, 3) : m.fa;
      return t;
    });
    disc.name = el('text', { class: disc.fa ? 'disc-name fa' : 'disc-name' }, g);
    disc.name.textContent = disc.title;
    disc.marks = occasions.filter((o) => o.cal === disc.cal).map((o) => {
      const c = el('circle', { class: `mark ${o.occasion} holiday-${o.holiday || 'no'}`, r: 4.5 }, g);
      el('title', {}, c).textContent = `${o.country ? o.country + ': ' : ''}${o.name}, ${gDate(o.from)} · ${jDate(o.from)}`;
      return c;
    });
  }
  const highlight = el('g', { class: 'highlight' });
  const spans = DISCS.map((disc) => el('path', { class: `span span-${disc.cal}` }, highlight));
  const edges = [0, 1].map(() => el('polyline', { class: 'edge' }, highlight));
  const needle = el('polyline', { class: 'today-thread' });
  const dots = DISCS.map(() => el('circle', { class: 'today-dot', r: 5 }));
  const centre = el('g', { class: 'centre' });
  const lines = [0, 1, 2, 3].map((i) => el('text', { class: ['small', 'big', 'big fa', 'big fa hijri'][i] }, centre));
  const threads = byCal.jalali.months.map(() => el('polyline', { class: 'thread' }, threadsBelow));

  function render() {
    for (const disc of DISCS) {
      disc.base.setAttribute('d', arc(disc, 0, DAYS, disc.r1, disc.r2));
      disc.months.forEach((m, i) => {
        disc.bands[i].setAttribute('d', arc(disc, m.from, m.from + m.days, disc.r1, disc.r2));
        const [x, y, s] = P(disc, (disc.r1 + disc.r2) / 2, m.from + m.days / 2);
        const label = disc.labels[i];
        label.setAttribute('x', x.toFixed(1)); label.setAttribute('y', (y + 5 * s).toFixed(1));
        label.setAttribute('font-size', ((disc.fa ? 15 : 13) * s).toFixed(1));
        label.setAttribute('opacity', m.days < 12 ? 0 : 1);
      });
      const [nx, ny, ns] = P(disc, disc.r2 + 14, own[disc.cal] * (1 - view.twist) - DAYS * 0.012);
      disc.name.setAttribute('x', nx.toFixed(1)); disc.name.setAttribute('y', ny.toFixed(1));
      disc.name.setAttribute('font-size', (12 * ns).toFixed(1));
      disc.name.setAttribute('opacity', view.spread > 0.3 || disc.cal === 'gregorian' ? 1 : 0);
      const marks = occasions.filter((o) => o.cal === disc.cal);
      disc.marks.forEach((c, i) => {
        const [x, y, s] = P(disc, disc.r1 + 7, marks[i].from + 0.5);
        c.setAttribute('cx', x.toFixed(1)); c.setAttribute('cy', y.toFixed(1)); c.setAttribute('r', (4.2 * s).toFixed(1));
      });
    }
    // threads at each Jalali month's first day, through all three discs
    byCal.jalali.months.forEach((m, i) => {
      threads[i].setAttribute('points', DISCS.map((d) => P(d, d.r2, m.from).slice(0, 2).map((v) => v.toFixed(1)).join(',')).join(' '));
    });
    if (selected) {
      DISCS.forEach((d, i) => spans[i].setAttribute('d', arc(d, selected.from, selected.from + selected.days, d.r1 - 3, d.r2 + 3)));
      [selected.from, selected.from + selected.days].forEach((t, i) =>
        edges[i].setAttribute('points', DISCS.map((d) => P(d, d.r2 + 3, t).slice(0, 2).map((v) => v.toFixed(1)).join(',')).join(' ')));
    }
    highlight.setAttribute('visibility', selected ? 'visible' : 'hidden');
    // a thread joins the same day on every disc: straight when the days line up, a long
    // chord across the discs when each calendar starts at its own new year, so it fades
    const lined = view.twist * view.twist;
    threadsBelow.setAttribute('opacity', (0.7 * lined).toFixed(2));
    edges.forEach((e) => e.setAttribute('opacity', lined.toFixed(2)));
    needle.setAttribute('opacity', lined.toFixed(2));
    if (TODAY !== null) {
      const pts = DISCS.map((d) => P(d, d.r2 + 4, TODAY + 0.5));
      needle.setAttribute('points', pts.map((p) => p.slice(0, 2).map((v) => v.toFixed(1)).join(',')).join(' '));
      pts.forEach((p, i) => { dots[i].setAttribute('cx', p[0].toFixed(1)); dots[i].setAttribute('cy', p[1].toFixed(1)); });
    }
    const [cx, cy, cs] = P(byCal.jalali, 0, 0);
    centre.setAttribute('transform', `translate(${cx.toFixed(1)} ${cy.toFixed(1)}) scale(${cs.toFixed(3)})`);
    centre.setAttribute('opacity', view.spread < 0.5 ? 1 : 0);
  }

  function centreText() {
    const t = TODAY === null ? 0 : TODAY;
    const d = new Date(FIRST.getTime() + t * 864e5);
    const words = [d.toLocaleDateString('en-GB', { weekday: 'long', timeZone: 'UTC' }), gDate(t, false), jDate(t), hDate(t)];
    lines.forEach((line, i) => { line.textContent = words[i]; line.setAttribute('y', [-44, -12, 22, 52][i]); });
  }

  const readout = root.querySelector('.discs-readout');
  function choose(cal, m, hover = false) {
    selected = { cal, from: m.from, days: m.days, hover };
    const a = m.from, b = m.from + m.days - 1;
    const name = cal === 'jalali' ? `${m.fa} ${fa(JYEAR)}` : cal === 'hijri' ? `${m.fa} ${fa(m.year)}` : `${m.name} ${m.year}`;
    readout.replaceChildren();
    const strong = document.createElement('strong');
    strong.textContent = name;
    if (cal !== 'gregorian') { strong.lang = 'fa'; strong.dir = 'rtl'; }
    const parts = [
      ['Gregorian', `${gDate(a, false)} to ${gDate(b)}`, ''],
      ['Jalali', `${jDate(a)} تا ${jDate(b)}`, 'fa'],
      ['Hijri', `${hDate(a)} تا ${hDate(b)}`, 'fa'],
    ].filter((p) => p[0].toLowerCase() !== cal);
    readout.append(strong);
    for (const [, text, lang] of parts) {
      readout.append(' · ');
      const span = document.createElement(lang ? 'bdi' : 'span');
      if (lang) span.lang = lang;
      span.textContent = text;
      readout.append(span);
    }
    for (const disc of DISCS) disc.bands.forEach((band, i) => band.classList.toggle('chosen', disc.cal === cal && disc.months[i] === m));
    render();
  }

  // ── motion ──
  let moving = false;
  function step() {
    let still_ = true;
    for (const k of Object.keys(view)) {
      const d = goal[k] - view[k];
      if (Math.abs(d) > 1e-4) { view[k] += still ? d : d * 0.14; still_ = false; } else view[k] = goal[k];
    }
    render();
    if (!still_) requestAnimationFrame(step); else moving = false;
  }
  const go = () => { if (!moving) { moving = true; requestAnimationFrame(step); } };

  for (const b of root.querySelectorAll('[data-mode]')) {
    b.addEventListener('click', () => {
      Object.assign(goal, modes[b.dataset.mode]);
      if (b.dataset.mode === 'flat') goal.turn = 0;
      for (const o of root.querySelectorAll('[data-mode]')) o.setAttribute('aria-pressed', String(o === b));
      go();
    });
  }
  const twist = root.querySelector('.discs-twist input');
  twist.addEventListener('input', () => { goal.twist = twist.value / 100; go(); });

  let drag = null;
  svg.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY, turn: goal.turn, tilt: goal.tilt }; svg.setPointerCapture(e.pointerId); });
  svg.addEventListener('pointermove', (e) => {
    if (!drag) return;
    goal.turn = drag.turn + (e.clientX - drag.x) / 160;
    goal.tilt = Math.max(0, Math.min(1.35, drag.tilt + (e.clientY - drag.y) / 220));
    if (goal.tilt > 0.05 && goal.spread < 1) goal.spread = 1;
    go();
  });
  svg.addEventListener('pointerup', () => { drag = null; });
  svg.addEventListener('keydown', (e) => {
    const k = { ArrowLeft: ['turn', -0.15], ArrowRight: ['turn', 0.15], ArrowUp: ['tilt', -0.1], ArrowDown: ['tilt', 0.1] }[e.key];
    if (!k) return;
    e.preventDefault();
    goal[k[0]] = k[0] === 'tilt' ? Math.max(0, Math.min(1.35, goal.tilt + k[1])) : goal.turn + k[1];
    go();
  });
  svg.addEventListener('mouseleave', () => { if (selected && selected.hover) { selected = null; readout.textContent = ''; for (const d of DISCS) d.bands.forEach((b) => b.classList.remove('chosen')); render(); } });

  centreText();
  const now = TODAY === null ? byCal.jalali.months[0] : inMonth('jalali', TODAY);
  if (now) choose('jalali', now);
  render();
})();
