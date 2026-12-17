#!/usr/bin/env python3
"""Write a silkpage site (layout.xml + one <webpage> per candidate) from Git.

    collect.py candidates.json OUTDIR

Commits, files and diffs are read from Git. Findings ("evidence"), their
meaning ("information") and the conclusions ("insight") come from the JSON.
Every lineage step names the steps it rests on; unknown names are an error.
"""
import json, re, subprocess, sys
from pathlib import Path
import xml.etree.ElementTree as ET

DB, XL, XMLNS = "http://docbook.org/ns/docbook", "http://www.w3.org/1999/xlink", "http://www.w3.org/XML/1998/namespace"
ET.register_namespace("db", DB); ET.register_namespace("xlink", XL)
MAX_LINES = 250
BAD = re.compile("[^\t\n\r\x20-퟿-�\U00010000-\U0010ffff]")


def el(parent, tag, text=None, **attrs):
    e = ET.SubElement(parent, tag if tag in ("sidebar", "head", "title", "summary") else f"{{{DB}}}{tag}")
    for k, v in attrs.items():
        e.set({"id": f"{{{XMLNS}}}id", "href": f"{{{XL}}}href", "label": f"{{{XL}}}label"}.get(k, k), str(v))
    if text is not None:
        e.text = BAD.sub("�", str(text))
    return e


def git(repo, *args, ok=(0,)):
    p = subprocess.run(["git", "-C", str(repo), "-c", "core.quotepath=off", *args], capture_output=True)
    if p.returncode not in ok:
        sys.exit(f"git {' '.join(args)}: {p.stderr.decode()}")
    return p.stdout.decode("utf-8", "replace")


def split_diff(text):
    """[(path, added, removed, [lines])]"""
    out = []
    for part in re.split(r"(?m)^(?=diff --git )", text):
        if not part.startswith("diff --git "):
            continue
        lines = part.splitlines()
        new = next((l[4:] for l in lines if l.startswith("+++ ")), "/dev/null")
        old = next((l[4:] for l in lines if l.startswith("--- ")), "/dev/null")
        name = (new if new != "/dev/null" else old).strip().strip('"')
        name = name[2:] if name[:2] in ("a/", "b/") else lines[0].split(" b/")[-1].strip('"')
        start = next((i for i, l in enumerate(lines) if l.startswith("@@")), None)
        body = lines[start:] if start is not None else ["(no text changes to show)"]
        out.append((name, sum(l.startswith("+") for l in body), sum(l.startswith("-") for l in body), body))
    return out


def facts(root, c):
    repo = Path(root, c["repo"])
    if "head" in c:
        rng = f"{c['base']}..{c['head']}"
        log = git(repo, "log", "--no-merges", "--reverse", "--date=short", "--format=%H%x1f%an%x1f%ad%x1f%s", rng)
        commits = [l.split("\x1f") for l in log.splitlines()]
        return commits, split_diff(git(repo, "diff", "--no-color", f"{c['base']}...{c['head']}"))
    files = split_diff(git(repo, "diff", "--no-color", "HEAD", "--", *c["paths"]))
    for f in git(repo, "ls-files", "-z", "--others", "--exclude-standard", "--", *c["paths"]).split("\0"):
        if f:
            files += split_diff(git(repo, "diff", "--no-color", "--no-index", "--", "/dev/null", f, ok=(0, 1)))
    return [], files


def step(parent, ident, label, rests):
    s = el(parent, "listitem", id=ident, linkend=" ".join(rests))
    el(s, "para", label)


def page(root, c, out):
    commits, files = facts(root, c)
    if not files:
        sys.exit(f"{c['id']}: no changes found; is this candidate out of date?")
    add, rem = sum(f[1] for f in files), sum(f[2] for f in files)
    w = ET.Element("webpage", id=c["id"], role=c["verdict"])
    h = el(w, "head"); el(h, "title", c["title"]); el(h, "summary", c["why"])
    sb = el(w, "sidebar", role="item-metadata")
    vl = el(sb, "variablelist")
    src = c["head"] if "head" in c else "Uncommitted files on this Mac"
    for k, v in (("Repository", c["github"]), ("From", src.replace("origin/", "")), ("Into", c["base"].replace("origin/", "")),
                 ("Commits", len(commits) or "None yet"), ("Files", len(files)), ("Lines", f"+{add:,} −{rem:,}")):
        ve = el(vl, "varlistentry"); el(ve, "term", k); el(el(ve, "listitem"), "para", v)
    el(w, "para", c["next"], role="next")

    lin = el(w, "section", role="lineage")
    known = ["files"]
    data = el(lin, "itemizedlist", role="data")
    step(data, "files", f"{len(files)} changed file{'s' * (len(files) != 1)}", [])
    for sha, _, _, subj in commits:
        step(data, "c" + sha[:7], f"{sha[:7]} {subj}", ["files"]); known.append("c" + sha[:7])
    if not commits:
        step(data, "wt", "Not committed yet", ["files"])
    else:
        step(data, "branch", src.replace("origin/", "") + (" on GitHub" if src.startswith("origin/") else ", local only"), ["c" + x[0][:7] for x in commits])
    known += [e[0] for e in c["evidence"]]
    for strand in ("information", "insight"):
        lst = el(lin, "itemizedlist", role=strand)
        for ident, label, rests in c[strand]:
            missing = [r for r in rests if r not in known]
            if missing or ident in known:
                sys.exit(f"{c['id']}/{ident}: unknown or repeated step {missing or ident}")
            # "files" in the JSON means the change as Git last holds it: the branch, or the working tree.
            tip = "branch" if commits else "wt"
            step(lst, ident, label, [tip if r == "files" else r for r in rests]); known.append(ident)

    ev = el(w, "section", role="evidence")
    for ident, title, how, result in c["evidence"]:
        s = el(ev, "section", id=ident); el(s, "title", title)
        el(s, "para", how, role="how"); el(s, "para", result, role="result")
    cs = el(w, "section", role="commits")
    for sha, who, when, subj in commits:
        s = el(cs, "section"); el(s, "title", subj)
        pushed = c["head"].startswith("origin/")
        el(s, "link", sha[:7], **({"href": f"https://github.com/{c['github']}/commit/{sha}"} if pushed else {}))
        el(s, "author", who); el(s, "date", when)
    fs = el(w, "section", role="files")
    for name, a, r, body in files:
        s = el(fs, "section", added=a, removed=r); el(s, "title", name)
        pl = el(s, "programlisting")
        for l in body[:MAX_LINES]:
            kind = "hunk" if l.startswith("@@") else {"+": "add", "-": "del"}.get(l[:1], "ctx")
            el(pl, "line", l, role=kind)
        if len(body) > MAX_LINES:
            el(s, "para", f"Showing the first {MAX_LINES} of {len(body):,} lines.", role="cut")
    ET.ElementTree(w).write(out / f"{c['id']}.xml", encoding="utf-8", xml_declaration=True)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    cfg, out = json.loads(Path(sys.argv[1]).read_text("utf-8")), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    layout = ET.Element("layout")
    ET.SubElement(layout, "config", param="title", value=cfg["title"])
    toc = ET.SubElement(layout, "toc", page="index.xml", filename="index.html")
    for c in cfg["candidates"]:
        page(cfg["root"], c, out)
        ET.SubElement(toc, "tocentry", page=f"{c['id']}.xml", dir=c["id"], filename="index.html")
    idx = ET.Element("webpage", id="index"); h = el(idx, "head"); el(h, "title", cfg["title"]); el(h, "summary", cfg["summary"])
    ex = el(idx, "variablelist", role="excluded")
    for k, v in cfg["excluded"]:
        ve = el(ex, "varlistentry"); el(ve, "term", k); el(el(ve, "listitem"), "para", v)
    ET.ElementTree(idx).write(out / "index.xml", encoding="utf-8", xml_declaration=True)
    ET.ElementTree(layout).write(out / "layout.xml", encoding="utf-8", xml_declaration=True)


main()
