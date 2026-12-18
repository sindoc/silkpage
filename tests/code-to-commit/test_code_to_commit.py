#!/usr/bin/env python3
"""The Code to Commit site, from a small plan that singine could have written.

fixture/plan.xml          two repositories with work (one needs the other) and one without
fixture/workspace.rdf     DOAP: their descriptions
fixture/findings.skos.rdf SKOS: what each finding means (a copy of singine's)

    python3 tests/code-to-commit/test_code_to_commit.py

Needs java and Saxon (make saxon).
"""

import re
import shutil
import subprocess
import tempfile
import unittest
from html.parser import HTMLParser
from pathlib import Path

HERE = Path(__file__).resolve().parent
HOME = HERE.parent.parent
TEMPLATES = HOME / "templates" / "code-to-commit"
SAXON = sorted((HOME / "tools" / "saxon").glob("*.jar"))


class Page(HTMLParser):
    def __init__(self, path):
        super().__init__()
        self.ids, self.links, self.text, self.classes = set(), [], [], set()
        self.feed(path.read_text(encoding="utf-8"))
        self.text = " ".join(" ".join(self.text).split())

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a:
            self.ids.add(a["id"])
        if tag == "a" and "href" in a:
            self.links.append(a["href"])
        self.classes.update((a.get("class") or "").split())

    def handle_data(self, data):
        self.text.append(data)


@unittest.skipUnless(SAXON and shutil.which("java"), "needs java and Saxon: make saxon")
class CodeToCommitTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.out = Path(tempfile.mkdtemp())
        shutil.copytree(HERE / "fixture", cls.out / "xml")
        p = subprocess.run(["java", "-cp", ":".join(map(str, SAXON)), "net.sf.saxon.Transform",
                            f"-s:{cls.out / 'xml/plan.xml'}", f"-xsl:{TEMPLATES / 'code-to-commit.xsl'}",
                            f"-o:{cls.out / 'index.html'}"], capture_output=True, text=True)
        assert p.returncode == 0, p.stderr
        for f in ("code-to-commit.css", "code-to-commit.js"):
            shutil.copy(TEMPLATES / f, cls.out)
        cls.index = Page(cls.out / "index.html")
        cls.site = Page(cls.out / "repo/site.html")
        cls.engine = Page(cls.out / "repo/engine.html")

    def test_one_page_per_repository(self):
        self.assertEqual(sorted(p.name for p in (self.out / "repo").iterdir()), ["engine.html", "quiet.html", "site.html"])

    def test_order_and_summary(self):
        text = self.index.text
        self.assertIn("2 repositories with work to push. 1 blocked: site. Ready: engine.", text)
        self.assertLess(text.index("engine Ready"), text.index("site Blocked"))
        self.assertIn("Nothing to do", text)

    def test_needs_and_needed_by_are_the_same_link_both_ways(self):
        self.assertIn("Needs engine", self.site.text)
        self.assertIn("engine.html", self.site.links)
        self.assertIn("Needed by site", self.engine.text)
        self.assertIn("site.html", self.engine.links)
        self.assertIn("run.sh:2", self.site.text)                     # the evidence, linked to the file

    def test_findings_and_files_link_to_each_other(self):
        for page in (self.site, self.engine):
            local = [h[1:] for h in page.links if h.startswith("#")]
            self.assertEqual([h for h in local if h not in page.ids], [], "links to nothing")
        self.assertIn("f-settings_py", self.site.ids)
        self.assertIn("#f-settings_py", self.site.links)              # finding → file
        self.assertTrue(any(h.startswith("#x-") for h in self.site.links))  # file → finding
        self.assertIn("#c-bbbbbbb", self.site.links)                  # file → commit
        self.assertIn("#f-run_sh", self.site.links)                   # commit → file

    def test_labels_come_from_skos_and_descriptions_from_doap(self):
        self.assertIn("Blocks the pull request", self.site.text)
        self.assertIn("revoke it", self.site.text)                    # skos:definition
        self.assertIn("Pages from what the engine prepares", self.site.text)   # doap:shortdesc
        self.assertIn("xml/workspace.rdf", self.index.links)

    def test_what_the_page_says_about_the_repository(self):
        text = self.site.text
        for words in ("#7 Run it", "1 failing", "2 commits there that this branch does not have",
                      "Kept out on purpose", "private.md", "only here"):
            self.assertIn(words, text)
        self.assertIn("copy", self.engine.classes)                    # commands can be copied
        self.assertNotRegex(text, r"\{[@a-z$]")                       # no template left unexpanded

    def test_secrets_stay_masked(self):
        html = (self.out / "repo/site.html").read_text(encoding="utf-8")
        self.assertIsNone(re.search(r"AKIA[0-9A-Z]{16}", html))


if __name__ == "__main__":
    unittest.main()
