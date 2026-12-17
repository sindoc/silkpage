// photo-review/review.js - keyboard review of photo groups.
//
// Talks to `singine photo serve`:
//   GET  /decisions   -> lines "uuid<TAB>decision"   (decisions made earlier)
//   POST /decisions   <- lines "uuid<TAB>keep|delete" (appended to decisions.tsv)
//
// Every decision is saved the moment it is made, so closing the tab loses nothing.

const groups = [...document.querySelectorAll(".group")];
let g = 0;        // focused group
let i = 0;        // cursor within the focused group
let hideDecided = false;

const items = (group) => [...group.querySelectorAll(".item")];

function save(pairs) {
  const body = pairs.map(([uuid, d]) => `${uuid}\t${d}`).join("\n");
  return fetch("decisions", { method: "POST", body });
}

function mark(item, decision) {
  item.classList.remove("keep", "delete");
  if (decision === "keep" || decision === "delete") item.classList.add(decision);
}

function decide(pairs) {
  pairs.forEach(([item, d]) => mark(item, d));
  save(pairs.map(([item, d]) => [item.dataset.uuid, d]));
  refresh();
}

function isDecided(group) {
  return items(group).every((it) => it.classList.contains("keep") || it.classList.contains("delete"));
}

function refresh() {
  const done = groups.filter(isDecided).length;
  groups.forEach((gr) => {
    gr.classList.toggle("decided", isDecided(gr));
    gr.classList.toggle("hide", hideDecided);
  });
  document.getElementById("progress").textContent = `${done} of ${groups.length} groups decided`;
}

function focus(nextG, nextI = 0) {
  if (!groups.length) return;
  g = Math.max(0, Math.min(groups.length - 1, nextG));
  const its = items(groups[g]);
  i = Math.max(0, Math.min(its.length - 1, nextI));
  document.querySelectorAll(".focus, .cursor").forEach((el) => el.classList.remove("focus", "cursor"));
  groups[g].classList.add("focus");
  its[i].classList.add("cursor");
  groups[g].scrollIntoView({ block: "center", behavior: "smooth" });
}

function step(direction) {           // next/previous group, skipping hidden ones
  let n = g + direction;
  while (n >= 0 && n < groups.length && hideDecided && isDecided(groups[n])) n += direction;
  focus(n);
}

document.addEventListener("keydown", (e) => {
  if (e.metaKey || e.ctrlKey || e.altKey) return;
  const its = items(groups[g]);
  const all = (d) => its.map((it) => [it, d]);
  switch (e.key) {
    case " ":          decide(its.map((it) => [it, it.classList.contains("pick") ? "keep" : "delete"])); step(1); break;
    case "a":          decide(all("keep"));   step(1); break;
    case "x":          decide(all("delete")); step(1); break;
    case "k":          decide([[its[i], "keep"]]);   break;
    case "d":          decide([[its[i], "delete"]]); break;
    case "ArrowRight": focus(g, i + 1); break;
    case "ArrowLeft":  focus(g, i - 1); break;
    case "ArrowDown": case "j": step(1);  break;
    case "ArrowUp":           step(-1); break;
    case "u":          hideDecided = !hideDecided; refresh(); break;
    default: return;
  }
  e.preventDefault();
});

// Click a photo to toggle keep <-> delete.
groups.forEach((gr, gi) => items(gr).forEach((it, ii) => it.addEventListener("click", () => {
  focus(gi, ii);
  decide([[it, it.classList.contains("keep") ? "delete" : "keep"]]);
})));

// Restore earlier decisions, then start at the first undecided group.
fetch("decisions").then((r) => r.text()).then((text) => {
  const known = new Map(text.split("\n").filter(Boolean).map((l) => l.split("\t")));
  document.querySelectorAll(".item").forEach((it) => mark(it, known.get(it.dataset.uuid)));
  refresh();
  const first = groups.findIndex((gr) => !isDecided(gr));
  focus(first === -1 ? 0 : first);
});
