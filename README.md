# SilkPage

**SilkPage** is an XML-based web publishing framework evolved from
[DocBook Website](http://docbook.sourceforge.net/). It provides a structured,
standards-compliant approach to publishing websites using XML content with XSL and CSS
presentation layers.

> Version 0.6.0 — © 2004–2009 [MarkupWare](http://www.markupware.com/)

---

## SilkPage today, by example

SilkPage was designed to keep **content apart from the code that renders it**. XML holds
what you say, and XSL and CSS decide how it looks. It still works that way, and now it
also has a request/response engine behind it: [singine](https://github.com/sindoc/singine).
SilkPage renders the pages; singine answers them.

### 🧭 The Decision Hub

A local website for planning and governance: topics, time, people, feeds and messages.
Every page is a request to singine over mutual TLS, answered in XML and rendered with
XSLT 1.0 under a strict Content Security Policy (no inline scripts, no styles in markup).

```bash
singine up && bin/silkpage serve        # the hub, on https://localhost:8450/
bin/silkpage render < answer.xml > page.html
```

| Page | What it shows |
|---|---|
| **Time** | The year wheel, seasons, weeks and days in the Gregorian and Jalali calendars, with the Hijri one alongside |
| **Occasions** | Birthdays, Iran's Jalali and Hijri days and another country's holidays on one wheel. The Hijri year is a spiral. Downloads as CSV and ICS |
| **Birthdays** | Add, change and forget a birthday, each in the calendar the person remembers it by |
| **Three discs** | The same year on three stacked discs (Gregorian, Jalali, Hijri). Tilt them apart or lay them flat; a month on one shows where it falls on the others |
| **People** | Everyone you know, from contacts and LinkedIn, each with a picture you paste in (⌘V) or drop |
| **Feeds** | The RSS and Atom feeds you follow (`bin/silkpage feed add URL`) |

### 🛠 Websites from XML

```bash
bin/silkpage build --site www/silkpage.markupware.com   # a DocBook Website site to HTML
bin/silkpage serve site=www/silkpage.markupware.com     # build it and serve on :4250
bin/silkpage graph ~/ws/ai                              # a website from a Logseq graph
bin/silkpage commit                                     # the Code to Commit site for your repositories
```

### 🔒 Your content and the code

This repository is public and holds **code only**: the stylesheets, scripts and templates
that render pages, and SilkPage's own sites. Your content goes to a private repository
(sindoc/private-content on Bitbucket, cloned at `~/ws/private-content`). That covers your
pages, people, photos, birthdays, databases and reviews of your workspace.

The rule is enforced, not just asked for:

- **`content-policy`** names what may be committed: `allow` lines for code, `deny` lines
  for user content wherever it turns up (`*.db`, `birthdays*`, `photos/*.xml`, keys,
  tokens…). Anything no line names is refused, so a new site under `www/` is user content
  until it is added.
- **On GitHub:** `.github/workflows/content.yml` runs `tools/content-check.py --all` on every
  push and pull request. Make it a required check on `main` and nothing that fails it can
  be merged.
- **Before each commit:** `make hooks` turns on `.githooks/pre-commit`, which refuses a
  staged file the policy refuses.

```bash
make hooks                                  # once per clone
make content-check                          # every tracked file against the policy
python3 tools/content-check.py photos/x.xml # would this be refused?
singine private save --push                 # your content, to the private repository
```

---

## History

| Period | Host | VCS |
|--------|------|-----|
| 2004–2008 | [java.net](https://java.net) (`cvs.dev.java.net` → `svn.java.net`) | CVS, then SVN |
| 2008–2024 | [Launchpad.net](https://launchpad.net) | Bazaar |
| 2024–present | [GitHub — sindoc/silkpage](https://github.com/sindoc/silkpage) | Git |

SilkPage was created in December 2004 and originally developed on java.net (first under CVS,
later migrated to SVN). After java.net was decommissioned in 2017, the project was hosted on
Launchpad. It is now preserved and maintained on GitHub.

---

## What is SilkPage?

SilkPage turns XML-authored content into standard-compliant XHTML websites. Its mission is to
provide an outstanding web publishing framework built around XML markup languages and web
standards.

Key differentiators from its ancestor DocBook Website:

- **WaSP-compliant XHTML output** — valid XHTML 1.0 Strict/Transitional
- **Richer XSL/CSS customization** — separate XSL and CSS customization layers per site
- **XML feed support** — integrated RSS 1.0 / RDF / Atom feed generation
- **Ant-driven automation** — Apache Ant build system for preview, publish, and scaffolding
- **Accessibility-first** — developed with accessibility and usability in mind

---

## Key Features

| Feature | Description |
|---------|-------------|
| **XML Content Management** | Website content authored entirely in XML |
| **WaSP Compliant** | Standards-compliant XHTML output |
| **Accessibility** | Accessibility and usability built in |
| **Separate Presentation Model** | XSL and CSS customization layers |
| **XML Feeds** | RSS 1.0, RDF/XML, and Atom feed generation |
| **CSS Themes** | Multiple ready-to-use themes: butterfly, mozilla, phenix, silkpage, simplebits, xwtk, ala, gimp, markupware, tabular, website, common |

---

## Supported Standards

- XHTML 1.0 (Strict / Transitional)
- XML 1.0 / XSLT 1.0
- CSS Level 1 & 2
- RSS 1.0 / RDF/XML
- Atom Syndication Format
- FOAF (Friend of a Friend)
- DOAP (Description of a Project)
- XML Catalogs (OASIS)

---

## Prerequisites

Before installing SilkPage, install the following:

| Software | Minimum Version | Notes |
|----------|----------------|-------|
| [Java SE](https://java.sun.com/) | 1.4 | Required |
| [Apache Ant](https://ant.apache.org/) | 1.6.1 | Required |
| [Saxon XSLT](http://saxon.sourceforge.net/) | — | Required (bundled in `-plus` distribution) |
| [Apache XML Commons Resolver](http://xml.apache.org/commons/) | — | Required (bundled) |
| [JTidy](http://jtidy.sourceforge.net/) | — | Required for XHTML validation (bundled) |
| [DocBook XSL Stylesheets](http://docbook.sourceforge.net/) | — | Optional (bundled in `-plus`) |
| [DocBook Website](http://docbook.sourceforge.net/) | — | Optional (bundled in `-plus`) |

**System requirements:** Pentium II or higher, 32 MB RAM, 20 MB disk space.

---

## Installation

### 1. Download

SilkPage is distributed in two bundles:

- **`silkpage-VERSION.zip`** — SilkPage only (requires separate DocBook resources)
- **`silkpage-VERSION-plus.zip`** — SilkPage + all required DocBook resources *(recommended)*

### 2. Unpack and verify

```bash
unzip silkpage-VERSION-plus.zip
cd silkpage-VERSION
ant -f src/xml/build/tasks.xml config
```

A successful install prints:

```
config:
  [echo] SilkPage (VERSION)
  [echo] user.name: jhe
  [echo] os.name: Linux
  [echo] temp.dir: /tmp
  [echo] DocBook Website installed ? true
  [echo] DocBook XSL installed ? true
```

---

## Directory Structure

```
silkpage-VERSION/          ← SILKPAGE_HOME
├── cfg/                   ← Configuration files
│   ├── catalog.xml        ← XML catalog for entity/URI resolution
│   └── tidy.properties    ← JTidy XHTML validation settings
├── docs/                  ← User Guide and documentation (DocBook XML)
├── share/
│   ├── lib/               ← Code libraries (JARs)
│   └── tools/             ← DocBook Website + DocBook XSL stylesheets
└── src/
    ├── css/               ← CSS stylesheets and themes
    ├── xml/               ← Ant build instructions
    └── xsl/               ← XSL stylesheets for XHTML output
```

---

## Usage — Ant Commands

Run all commands from `SILKPAGE_HOME` with:

```bash
ant -f src/xml/build/tasks.xml TARGET
```

| Target | Description |
|--------|-------------|
| `config` | Print configuration and verify installation |
| `scratch` | Generate a new website skeleton (scaffolding) |
| `preview` | Generate the website locally for preview |
| `publish` | Publish the generated website (e.g., via FTP) |

---

## Customization

SilkPage supports two levels of presentation customization:

- **XSL layer** — Override or extend the XSL stylesheets in `src/xsl/` to change the XHTML
  structure and rendering.
- **CSS layer** — Override or create CSS stylesheets in `src/css/` to control visual
  presentation. Multiple themes are provided out of the box.

---

## Documentation

A complete **DocBook XML User Guide** is included in [`docs/`](docs/). It covers:

- Introduction and key concepts
- System requirements and installation
- Usage and workflow
- Global and per-instance configuration files
- Ant command reference
- FAQ and troubleshooting
- Glossary and resources

To build the HTML version of the user guide:

```bash
cd docs
make html-chunk   # chunked HTML (one file per section)
make html         # single-page HTML
make pdf          # PDF via FOP
```

## Testing

The repository includes a first regression test for the HTML5 audio feature:

- `make test-case-01` builds the website and verifies that the generated
  `docs/audio/index.html` page contains the expected `audio`, `source`, and
  `track` HTML output.

## Contributing

Contribution policy and inbound licensing requirements are described in
[`CONTRIBUTING.md`](CONTRIBUTING.md). Contributor agreement templates live in
[`legal/`](legal/).

---

## Authors

- **Javad K. Heshmati** — `javad@khakbaz.com` (MarkupWare)
- **Sina K. Heshmati** — `sina@khakbaz.com` (MarkupWare)

---

## License

- **Software**: GNU GPL, with intended support for a separate commercial license model
- **Documentation**: GNU Free Documentation License 1.1+
- **Commercial licensing policy**: see `COMMERCIAL-LICENSING.md`
- **Third-party review checklist**: see `THIRD_PARTY_NOTICES.md`

---

## Project Links

- **GitHub**: https://github.com/sindoc/silkpage
- **Original java.net project**: https://silkpage.dev.java.net/ *(archived/offline)*
- **Launchpad**: https://launchpad.net/silkpage *(archived)*
