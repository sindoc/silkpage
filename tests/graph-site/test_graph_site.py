#!/usr/bin/env python3
"""Follow a Logseq page through SilkPage: Markdown, DocBook, HTML, CSS, JavaScript.

graph/      a small Logseq graph with one page for each construct
xml/        the DocBook that singine makes of it
html/       the <main> of each page that graph-site.xsl makes of xml/

    python3 tests/graph-site/test_graph_site.py                run the tests
    python3 tests/graph-site/test_graph_site.py --show table   print one page at every stage
    python3 tests/graph-site/test_graph_site.py --accept       write xml/ and html/ anew;
                                                               read `git diff` afterwards

To add a case, add a page to graph/pages and run --accept. The tests need
java and Saxon (make saxon). The Markdown stage needs singine, and the JavaScript stage node or
macOS's osascript; each is skipped without them. Set DOCBOOK_RNG to a copy of
https://cdn.docbook.org/schema/5.1/rng/docbook.rng to validate xml/ as well.
"""

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
from html import escape
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote

HERE = Path(__file__).resolve().parent
HOME = HERE.parent.parent
TEMPLATES = HOME / "templates" / "graph-site"
XSL = TEMPLATES / "graph-site.xsl"                      # HTML, CSS and JavaScript in one
TOKENS = HOME / "core/src/css/lutino/tokens.css"
DB = "{http://docbook.org/ns/docbook}"
SP = "{https://silkpage.markupware.com/ns/pattern}"
VOID = {"meta", "link", "input", "br", "hr", "img"}
INLINE = {"a", "em", "strong", "code", "span", "label", "input", "output"}


def silkpage(graph, out):
    return subprocess.run([str(HOME / "bin/silkpage"), "graph", str(graph), str(out)],
                          capture_output=True, text=True)


class Document(HTMLParser):
    """One HTML page: its tags, classes, ids and links, and its <main> laid out for reading."""

    def __init__(self, path):
        super().__init__()
        self.tags, self.classes, self.ids, self.links = set(), set(), [], []
        self.lines, self.depth, self.inside, self.verbatim = [""], 0, False, False
        self.text = path.read_text(encoding="utf-8")
        self.feed(self.text)
        self.main = "\n".join(line for line in self.lines if line.strip()) + "\n"

    def _line(self):
        self.lines.append("  " * self.depth)

    def handle_starttag(self, tag, attrs):
        values = dict(attrs)
        self.tags.add(tag)
        self.classes.update((values.get("class") or "").split())
        if "id" in values:
            self.ids.append(values["id"])
        self.links += [values[name] for name in ("href", "src") if name in values]
        self.inside = self.inside or tag == "main"
        if not self.inside:
            return
        if tag not in INLINE:
            self._line()
            self.depth += tag not in VOID
        self.lines[-1] += "<" + tag + "".join(f' {k}="{escape(v or "")}"' for k, v in attrs) + ">"
        self.verbatim = self.verbatim or tag == "pre"

    def handle_endtag(self, tag):
        if not self.inside:
            return
        if tag not in INLINE:
            self.depth -= 1
            opened = self.lines[-1].lstrip().startswith(f"<{tag}")
            if not opened and not self.verbatim:
                self._line()
        self.lines[-1] += f"</{tag}>"
        self.verbatim = self.verbatim and tag != "pre"
        self.inside = self.inside and tag != "main"

    def handle_data(self, data):
        if self.inside:
            self.lines[-1] += escape(data, quote=False)


def source(kind):
    """All <sp:css> or <sp:js> of the stylesheet."""
    return "\n".join(e.text for e in ET.parse(XSL).getroot().findall(SP + kind))


def css_rules():
    """[(selector, the rule as written)] with the rules inside @media included."""
    text = re.sub(r"/\*.*?\*/", "", source("css"), flags=re.S)
    return [(m.group(1).strip(), m.group(0).strip()) for m in re.finditer(r"([^{}]+)\{[^{}]*\}", text)]


def run_js(expression):
    """Evaluate an expression against the stylesheet's JavaScript outside a browser; None without an engine."""
    script = f"{source('js')}; JSON.stringify({expression})"
    for command in (["node", "-p", script], ["osascript", "-l", "JavaScript", "-e", script]):
        if shutil.which(command[0]):
            done = subprocess.run(command, capture_output=True, text=True)
            if done.returncode == 0:
                return json.loads(done.stdout)
            if "SyntaxError" in done.stderr:
                raise AssertionError(done.stderr)
    return None


class GraphSiteTest(unittest.TestCase):
    maxDiff = None

    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.out = Path(cls.tmp.name) / "a site"          # a space, as paths on a Mac have
        done = silkpage(HERE / "xml", cls.out)
        if done.returncode:
            raise AssertionError(done.stderr)
        cls.pages = {str(p.relative_to(cls.out)): Document(p) for p in sorted(cls.out.rglob("*.html"))}

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    # ── Markdown to DocBook, by singine ──

    @unittest.skipUnless(shutil.which("singine"), "singine is not installed")
    def test_singine_writes_the_expected_docbook(self):
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["singine", "logseq", "export-docbook", "--graph", str(HERE / "graph"),
                            "--output", tmp], check=True, capture_output=True)
            made = {p.relative_to(tmp): p.read_text() for p in Path(tmp).rglob("*.xml")}
        expected = {p.relative_to(HERE / "xml"): p.read_text() for p in (HERE / "xml").rglob("*.xml")}
        self.assertEqual(sorted(made), sorted(expected))
        for name in expected:
            with self.subTest(page=str(name)):
                self.assertEqual(made[name], expected[name])

    @unittest.skipUnless(os.environ.get("DOCBOOK_RNG"), "DOCBOOK_RNG is not set")
    def test_the_docbook_is_valid(self):
        for path in sorted((HERE / "xml/pages").glob("*.xml")):
            page = ET.parse(path).getroot()
            article = ET.Element(DB + "article", version="5.1")
            ET.SubElement(article, DB + "title").text = page.findtext("head/title")
            article.extend(page.findall("sidebar/*"))
            article.extend(e for e in page if e.tag.startswith(DB))
            if len(article) == 1:
                ET.SubElement(article, DB + "para")
            with self.subTest(page=path.name):
                done = subprocess.run(["xmllint", "--noout", "--relaxng", os.environ["DOCBOOK_RNG"], "-"],
                                      input=ET.tostring(article), capture_output=True)
                self.assertEqual(done.returncode, 0, done.stderr.decode())

    # ── DocBook to HTML ──

    def test_each_page_becomes_the_expected_html(self):
        expected = {p.stem: p.read_text() for p in (HERE / "html").glob("*.html")}
        self.assertEqual(sorted(expected), sorted(page_name(a) for a in self.pages))
        for address, page in self.pages.items():
            with self.subTest(page=address):
                self.assertEqual(page.main, expected[page_name(address)])

    def test_the_cases_cover_every_docbook_template(self):
        matched = set(re.findall(r"db:([a-z]+)", " ".join(
            t.get("match") for t in ET.parse(XSL).getroot() if t.get("match"))))
        used = {e.tag[len(DB):] for p in (HERE / "xml/pages").glob("*.xml")
                for e in ET.parse(p).iter() if e.tag.startswith(DB)}
        self.assertEqual(matched - used, set(), "templates that no case in graph/ reaches")

    def test_css_and_js_name_a_pattern_that_exists(self):
        sheet = ET.parse(XSL).getroot()
        matches = {t.get("match") for t in sheet if t.get("match")}
        named = {p for e in sheet if e.tag in (SP + "css", SP + "js")
                 for p in e.get("for").split(" | ") if p.startswith("db:")}
        self.assertEqual(named - matches, set())

    def test_the_pattern_list_names_html_css_and_javascript(self):
        listed = subprocess.run([str(HOME / "bin/silkpage"), "patterns"], capture_output=True, text=True).stdout
        self.assertRegex(listed, r"db:programlisting\n +HTML  figure\.code-block figcaption pre code\n"
                                 r" +CSS   \.code-block .*\n +JS    copyButton\n")

    def test_links_lead_somewhere_and_ids_are_unique(self):
        for address, page in self.pages.items():
            self.assertEqual(len(page.ids), len(set(page.ids)), address)
            for link in page.links:
                if not re.match(r"https?:|mailto:", link):
                    target = (self.out / address).parent / unquote(link)
                    self.assertTrue(target.is_file(), f"{address} links to {link}")

    def test_the_navigation_marks_the_current_page_and_opens_its_branch(self):
        leaf = self.pages["group/inner/leaf/index.html"].text
        nav = leaf[leaf.index('<nav class="site-nav"'):]
        self.assertRegex(nav, r'<a href="[^"]*group/inner/leaf/index.html" aria-current="page">Leaf</a>')
        self.assertEqual(leaf.count("aria-current"), 1)
        self.assertNotIn("Leaf", self.pages["table/index.html"].text.split('class="site-nav"')[1])

    def test_an_unknown_element_stops_the_build_and_keeps_the_old_site(self):
        with tempfile.TemporaryDirectory() as tmp:
            source, out = Path(tmp) / "xml", Path(tmp) / "out"
            shutil.copytree(HERE / "xml", source)
            self.assertEqual(silkpage(source, out).returncode, 0)
            page = source / "pages/table.xml"
            page.write_text(page.read_text().replace("db:informaltable", "db:mystery"))
            done = silkpage(source, out)
            self.assertNotEqual(done.returncode, 0)
            self.assertIn('no pattern for db:mystery in page "table"', done.stderr)
            self.assertIn("<table>", (out / "table/index.html").read_text())
            self.assertEqual(sorted(p.name for p in Path(tmp).iterdir()), ["out", "xml"])

    def test_a_directory_that_is_not_a_graph_site_is_left_alone(self):
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "thesis.txt").write_text("years of work")
            self.assertNotEqual(silkpage(HERE / "xml", tmp).returncode, 0)
            self.assertEqual([p.name for p in Path(tmp).iterdir()], ["thesis.txt"])

    @unittest.skipUnless(shutil.which("singine"), "singine is not installed")
    def test_a_layout_edited_by_hand_is_kept_and_can_be_built(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "out"
            self.assertEqual(silkpage(HERE / "graph", out).returncode, 0)
            self.assertEqual(silkpage(HERE / "graph", out).returncode, 0)     # a plain rebuild is fine
            layout = out / "xml/layout.xml"
            edited = re.sub(r'(?s)( *<tocentry page="pages/group.xml".*?</tocentry>\n)( *<tocentry page="pages/table.xml"[^\n]*\n)',
                            r"\2\1", layout.read_text())
            self.assertNotEqual(edited, layout.read_text())
            layout.write_text(edited)
            later = (out / "index.html").stat().st_mtime + 5
            os.utime(layout, (later, later))
            done = silkpage(HERE / "graph", out)
            self.assertNotEqual(done.returncode, 0)
            self.assertIn("was edited after the last build", done.stderr)
            self.assertEqual(layout.read_text(), edited)
            self.assertEqual(silkpage(out / "xml", out).returncode, 0)
            nav = (out / "index.html").read_text().split('class="site-nav"')[1]
            self.assertLess(nav.index("Table"), nav.index("Group"))

    def test_private_pages_stay_out(self):
        for path in self.out.rglob("*"):
            if path.is_file():
                self.assertNotIn("hunter2", path.read_text(encoding="utf-8"), path)
                self.assertNotIn("secret", str(path.relative_to(self.out)).lower())

    # ── HTML, CSS and JavaScript agree on the names ──

    def test_every_class_is_styled_and_every_styled_class_is_used(self):
        made = {name for page in self.pages.values() for name in page.classes}
        js = source("js")
        made |= {name for found in re.findall(r"class(?:Name =|:) '([\w -]+)'", js) for name in found.split()}
        made |= set(re.findall(r"classList\.(?:add|toggle)\('([\w-]+)'", js))
        styled = {name for selector, _ in css_rules() for name in re.findall(r"\.([a-z][\w-]*)", selector)}
        self.assertEqual(made - styled, set(), "in the HTML, but no sp:css has a rule")
        self.assertEqual(styled - made, set(), "in an sp:css, but nothing makes them")

    def test_every_css_variable_is_a_lutino_token(self):
        self.assertEqual(set(re.findall(r"var\((--[\w-]+)", source("css")))
                         - set(re.findall(r"(--[\w-]+):", TOKENS.read_text())), set())

    def test_the_script_finds_its_hooks_in_the_html(self):
        hooks = set(re.findall(r"(?:querySelector(?:All)?|^each)\('([^']+)'", source("js"), re.M))
        names = {n for page in self.pages.values() for n in {"." + c for c in page.classes} | page.tags}
        self.assertEqual(hooks - names, set())

    def test_the_map_is_the_same_every_time_and_stays_in_its_frame(self):
        call = "[1,2].map(() => layoutMap(5, [[0,1],[1,2],[3,4]], 300, 200, 20))"
        result = run_js(call)
        if result is None:
            self.skipTest("no JavaScript engine: neither node nor osascript runs")
        first, second = result
        self.assertEqual(first, second)
        self.assertEqual(len({tuple(p) for p in first}), 5)
        for x, y in first:
            self.assertTrue(20 <= x <= 280 and 20 <= y <= 180, (x, y))


def page_name(address):
    """index.html is the home page; a/b/index.html is a.b, as in xml/pages."""
    return address[:-len("/index.html")].replace("/", ".") if "/" in address else "index"


def accept():
    done = subprocess.run(["singine", "logseq", "export-docbook", "--graph", str(HERE / "graph"),
                           "--output", str(HERE / "xml")])
    if done.returncode:
        return done.returncode
    with tempfile.TemporaryDirectory() as tmp:
        done = silkpage(HERE / "xml", tmp)
        if done.returncode:
            print(done.stderr, file=sys.stderr)
            return 1
        shutil.rmtree(HERE / "html", ignore_errors=True)
        (HERE / "html").mkdir()
        for path in Path(tmp).rglob("*.html"):
            name = page_name(str(path.relative_to(tmp)))
            (HERE / "html" / f"{name}.html").write_text(Document(path).main)
    return 0


def show(name):
    layout = ET.parse(HERE / "xml/layout.xml").getroot()
    names = {p.stem for p in (HERE / "xml/pages").glob("*.xml")}
    if name not in names:
        print(f"no page {name}; there are: {', '.join(sorted(names))}", file=sys.stderr)
        return 1
    xml = HERE / "xml/pages" / f"{name}.xml"
    home = layout.find("toc").get("page") == f"pages/{name}.xml"
    with tempfile.TemporaryDirectory() as tmp:
        done = silkpage(HERE / "xml", tmp)
        if done.returncode:
            print(done.stderr, file=sys.stderr)
            return 1
        page = Document(Path(tmp) / ("index.html" if home else name.replace(".", "/") + "/index.html"))
    main = re.findall(r"<([a-z][a-z0-9]*)(?: class=\"([^\"]*)\")?", page.main)
    tags, classes = {t for t, _ in main}, {c for _, found in main for c in found.split()}

    def applies(selector):
        found = re.findall(r"\.([a-z][\w-]*)", selector)
        bare = re.findall(r"(?<![\w.:#\[-])([a-z][a-z0-9]*)(?![\w-]*\()", re.sub(r"\[[^\]]*\]", "", selector))
        return (found or bare) and set(found) <= classes and set(bare) <= tags

    title = ET.parse(xml).getroot().findtext("head/title")
    stages = [
        ("Logseq", (HERE / "graph/pages" / (title.replace("/", "___") + ".md")).read_text()),
        ("DocBook, made by singine", xml.read_text()),
        ("HTML, made by graph-site.xsl", page.main),
        ("CSS that applies, from graph-site.xsl", "\n".join(
            rule for selector, rule in css_rules() if any(applies(s) for s in selector.split(",")))),
        ("JavaScript that looks for it, from graph-site.xsl", "\n".join(
            line.strip() for line in source("js").splitlines()
            if any(f"'.{c}'" in line for c in classes)) or "none"),
    ]
    for heading, text in stages:
        print(f"── {heading} " + "─" * max(3, 70 - len(heading)) + f"\n\n{text.rstrip()}\n")
    return 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["--show"] and len(sys.argv) == 3:
        sys.exit(show(sys.argv[2]))
    if sys.argv[1:] == ["--accept"]:
        sys.exit(accept())
    unittest.main()
