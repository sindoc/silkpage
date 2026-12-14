// file-review/review.js - review one file at a time; every decision moves on to the next.
//
// The page is static HTML rendered by silkpage from DocBook <webpage> sources. This script
// talks to the review API (body[data-api], default /api/, served by `singine review serve`):
//
//   GET  decisions   -> lines "uuid<TAB>decision<TAB>target"   (earlier decisions)
//   POST decisions   <- lines "uuid<TAB>keep|delete|skip<TAB>target"   (header X-Review: 1)
//   GET  progress    -> lines "queue<TAB>decided<TAB>total"    (overview page)
//
// Decisions are saved the moment they are made; closing the tab loses nothing.

(() => {
  "use strict";

  const body = document.body;
  const API = body.dataset.api || "/api/";
  const api = (path, opts) => fetch(API + path, opts);
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

  const targets = $$("#targets li").map((li) => ({ key: li.dataset.key, path: li.dataset.path }));
  const decisions = new Map(); // uuid -> { decision, target }

  const parseDecisions = (text) =>
    text.split("\n").filter(Boolean).forEach((line) => {
      const [uuid, decision, target = ""] = line.split("\t");
      decisions.set(uuid, { decision, target });
    });

  // "Photos" files into Photos/YYYY/MM using the item's capture date.
  const expand = (item, path) => {
    const taken = item.dataset.taken || "";
    return path === "Photos" && taken.length >= 7 ? `Photos/${taken.slice(0, 4)}/${taken.slice(5, 7)}` : path;
  };

  const toggleHelp = () => { const h = $("#help"); h.hidden = !h.hidden; };

  // ── overview page ────────────────────────────────────────────────────────
  if (body.classList.contains("overview")) {
    api("progress").then((r) => r.text()).then((text) => {
      const rows = new Map(text.split("\n").filter(Boolean).map((l) => {
        const [q, done, total] = l.split("\t");
        return [q, [Number(done), Number(total)]];
      }));
      let resume = null;
      $$(".queues li").forEach((li) => {
        const [done, total] = rows.get(li.dataset.queue) || [0, Number(li.dataset.count)];
        $(".q-count", li).textContent = `${done} / ${total}`;
        $(".q-fill", li).style.width = total ? `${(100 * done) / total}%` : "0";
        li.classList.toggle("complete", total > 0 && done >= total);
        if (!resume && done < total) resume = $("a", li).getAttribute("href");
      });
      const r = $("#resume");
      if (resume) r.href = resume; else { r.textContent = "Everything has been reviewed ✓"; r.removeAttribute("href"); }
    });
    document.addEventListener("keydown", (e) => { if (e.key === "?") toggleHelp(); });
    $(".help-toggle").addEventListener("click", toggleHelp);
    return;
  }

  // ── queue page ───────────────────────────────────────────────────────────
  const items = $$("article.item");
  let cur = -1;
  let leaving = null;

  const isDecided = (item) => {
    const d = decisions.get(item.dataset.uuid);
    return d && (d.decision === "keep" || d.decision === "delete");
  };

  function progress() {
    const onPage = items.filter(isDecided).length;
    const all = [...decisions.values()].filter((d) => d.decision !== "skip").length;
    $("#progress").textContent =
      `${cur + 1} of ${items.length} here · ${onPage} decided here · ${all} of ${body.dataset.total} overall`;
  }

  function label(item) {
    const d = decisions.get(item.dataset.uuid);
    item.classList.remove("is-keep", "is-delete", "is-skip");
    const status = $(".status", item);
    if (!d) { status.textContent = ""; return; }
    item.classList.add(`is-${d.decision}`);
    status.textContent = d.decision === "keep"
      ? `✓ keep${d.target ? " → " + d.target : " (stays where it is)"}`
      : d.decision === "delete" ? "✗ delete" : "… skipped";
  }

  function load(item) {
    $$("[data-src]", item).forEach((el) => {
      if (el.getAttribute("src")) return;
      if (el.tagName === "IMG" && el.dataset.fallback) {
        el.onerror = () => { el.onerror = null; el.src = el.dataset.fallback; };
      }
      if (el.tagName === "VIDEO" && el.dataset.poster) el.poster = el.dataset.poster;
      el.src = el.dataset.src;
    });
    $$("pre[data-text]", item).forEach((pre) => {
      if (pre.dataset.loaded) return;
      pre.dataset.loaded = "1";
      fetch(pre.dataset.text).then((r) => (r.ok ? r.text() : Promise.reject(r.status)))
        .then((t) => { pre.textContent = t || "(empty file)"; })
        .catch(() => { pre.textContent = "(could not load this file's text)"; });
    });
  }

  function prefetch(item) {
    if (!item) return;
    const img = $("img[data-src]", item);
    if (img) new Image().src = img.dataset.src;
  }

  function show(n) {
    if (!items.length) return;
    n = Math.max(0, Math.min(items.length - 1, n));
    if (cur >= 0 && items[cur]) {
      items[cur].hidden = true;
      $$("video, audio", items[cur]).forEach((m) => m.pause());
    }
    $("#done").hidden = true;
    cur = n;
    const item = items[cur];
    item.hidden = false;
    load(item);
    prefetch(items[cur + 1]);
    history.replaceState(null, "", "#" + item.id);
    const suggested = item.dataset.target;
    $("#keep-target").textContent = suggested ? `→ ${suggested}` : "(in place)";
    label(item);
    progress();
  }

  function nextUndecided(from) {
    for (let i = from + 1; i < items.length; i++) if (!isDecided(items[i])) return i;
    for (let i = 0; i <= from && i < items.length; i++) if (!isDecided(items[i])) return i;
    return -1;
  }

  function finish() {
    if (cur >= 0) items[cur].hidden = true;
    $("#done").hidden = false;
    const next = body.dataset.next;
    const p = $("#done-next");
    if (next) {
      p.innerHTML = `Moving to the next queue… <a href="${next}">go now</a> · <kbd>Esc</kbd> to stay`;
      leaving = setTimeout(() => { location.href = next; }, 1500);
    } else {
      p.innerHTML = `Every queue is done. <a href="/">Back to the overview</a>`;
    }
    progress();
  }

  function advance() {
    const n = nextUndecided(cur);
    if (n === -1) finish(); else show(n);
  }

  function flash(msg) {
    const s = $(".status", items[cur]);
    if (s) s.textContent = msg;
  }

  function decide(decision, target = "") {
    const item = items[cur];
    if (!item || item.hidden) return;
    const uuid = item.dataset.uuid;
    decisions.set(uuid, { decision, target });
    label(item);
    api("decisions", { method: "POST", headers: { "X-Review": "1" }, body: `${uuid}\t${decision}\t${target}` })
      .then((r) => { if (!r.ok) throw new Error(r.status); })
      .catch(() => { decisions.delete(uuid); label(item); show(items.indexOf(item)); flash("⚠ not saved — is `singine review serve` running?"); });
    advance();
  }

  const keep = (path) => decide("keep", path === undefined ? items[cur].dataset.target : expand(items[cur], path));
  const openOriginal = () => window.open(`${API}content/${encodeURIComponent(items[cur].dataset.uuid)}`, "_blank", "noopener");

  // Target buttons from the layout's <config param="target">.
  const tb = $("#target-buttons");
  targets.forEach((t) => {
    const b = document.createElement("button");
    b.type = "button";
    b.className = "target";
    b.title = `Keep in ${t.path} (${t.key})`;
    b.innerHTML = `<kbd>${t.key}</kbd> ${t.path}`;
    b.addEventListener("click", () => keep(t.path));
    tb.appendChild(b);
  });

  const actions = {
    keep: () => keep(),
    delete: () => decide("delete"),
    skip: () => decide("skip"),
    next: () => show(cur + 1),
    prev: () => show(cur - 1),
    help: toggleHelp,
  };
  $$("[data-action]").forEach((b) => b.addEventListener("click", () => actions[b.dataset.action]()));

  document.addEventListener("keydown", (e) => {
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    if (e.target.closest("input, textarea, select")) return;
    if (e.key === "Escape") { if (leaving) { clearTimeout(leaving); leaving = null; $("#done-next").textContent = "Staying here."; } return; }
    const t = targets.find((x) => x.key === e.key);
    if (t) { keep(t.path); e.preventDefault(); return; }
    switch (e.key) {
      case "k": case "Enter": keep(); break;
      case "d": case "Delete": case "Backspace": decide("delete"); break;
      case "s": decide("skip"); break;
      case "ArrowRight": case "l": show(cur + 1); break;
      case "ArrowLeft": case "h": show(cur - 1); break;
      case "u": { const n = nextUndecided(cur); n === -1 ? finish() : show(n); break; }
      case "o": openOriginal(); break;
      case "?": toggleHelp(); break;
      default: return;
    }
    e.preventDefault();
  });

  // Restore earlier decisions, then start at the linked file or the first undecided one.
  api("decisions").then((r) => r.text()).catch(() => "").then((text) => {
    parseDecisions(text);
    items.forEach(label);
    const linked = items.findIndex((it) => "#" + it.id === location.hash);
    if (linked >= 0) return show(linked);
    const first = nextUndecided(-1);
    if (first === -1) { show(0); finish(); } else show(first);
  });
})();
