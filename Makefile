.PHONY: help status check docs-html docs-clean website-preview core-dist test-case-01 \
        graph-site test-graph-site saxon website-tools code-to-commit test-code-to-commit \
        wp-deliver wp-deliver-dir hooks content-check

help:
	@printf "silkpage commands:\n"
	@printf "  make status          Show git status\n"
	@printf "  make check           Check local build dependencies\n"
	@printf "  make docs-html       Build the standalone docs HTML output\n"
	@printf "  make docs-clean      Clean generated docs output\n"
	@printf "  make website-preview Run the Ant-based site preview if ant is installed\n"
	@printf "  make core-dist       Run the Ant-based core dist target if ant is installed\n"
	@printf "  make test-case-01    Run the first audio feature regression test\n"
	@printf "  make website-tools   Download XML Calabash and the DocBook stylesheets for build.sh\n"
	@printf "  make graph-site GRAPH=<dir>  Build a website from a Logseq graph (default ~/ws/ai)\n"
	@printf "  make saxon           Download the XSLT 3.0 processor that graph-site needs\n"
	@printf "  make test-graph-site Follow Logseq pages through DocBook, HTML, CSS and JavaScript\n"
	@printf "  make code-to-commit  Write the Code to Commit site for the workspace (dist/code-to-commit)\n"
	@printf "  make test-code-to-commit Render a sample plan and check the pages and their links\n"
	@printf "  make wp-deliver      Build the site and publish it into the singine WordPress (/silkpage/)\n"
	@printf "  make wp-deliver-dir SRC=<dir>  Publish an existing HTML dir into WordPress\n"
	@printf "  make hooks           Refuse commits that add user content (content-policy)\n"
	@printf "  make content-check   Check every tracked file against content-policy\n"

status:
	git status -sb

hooks:
	git config core.hooksPath .githooks

content-check:
	python3 tools/content-check.py --all

check:
	@for x in make xsltproc xmllint tidy zip java javac ant; do \
		printf "%s: " "$$x"; \
		command -v "$$x" || true; \
	done

docs-html:
	$(MAKE) -C docs html-single html-chunk css

docs-clean:
	$(MAKE) -C docs clean

website-preview:
	@if command -v ant >/dev/null 2>&1; then \
		ant -f www/silkpage.markupware.com/build.xml preview; \
	else \
		printf "ant is not installed; cannot run website preview\n" >&2; \
		exit 1; \
	fi

core-dist:
	@if command -v ant >/dev/null 2>&1; then \
		ant -f core/build.xml dist; \
	else \
		printf "ant is not installed; cannot run core dist\n" >&2; \
		exit 1; \
	fi

test-case-01:
	bash tests/test-case-01-audio.sh

# What build.sh needs, from the projects' own releases. Existing copies are kept.
GITHUB = https://github.com
website-tools:
	mkdir -p tools/download
	cd tools/download && curl -fsSLO $(GITHUB)/ndw/xmlcalabash1/releases/download/1.5.7-120/xmlcalabash-1.5.7-120.zip \
		&& curl -fsSLO "$(GITHUB)/docbook/xslt10-stylesheets/releases/download/snapshot%2F2020-06-03/docbook-xsl-snapshot.zip"
	cd tools/download && printf '%s  %s\n' \
		40a932910f36e78b445bd756acb405155d39b98541091298c0cf4971895cb8c3 xmlcalabash-1.5.7-120.zip \
		90299dcb7ec71f29695588fea4f4148666456d7abfe9cb06f9496fa441127b37 docbook-xsl-snapshot.zip | shasum -a 256 -c
	test -d tools/calabash || { unzip -q tools/download/xmlcalabash-1.5.7-120.zip -d tools/download \
		&& mv tools/download/xmlcalabash-1.5.7-120 tools/calabash; }
	test -d tools/docbook-xsl || { unzip -q tools/download/docbook-xsl-snapshot.zip -d tools/download \
		&& mv tools/download/docbook-xsl-snapshot tools/docbook-xsl; }
	rm -r tools/download

GRAPH ?= $(HOME)/ws/ai

# Saxon-HE (MPL 2.0) and the one library it needs, from Maven Central
MAVEN = https://repo1.maven.org/maven2
saxon:
	mkdir -p tools/saxon
	cd tools/saxon && curl -fsSO $(MAVEN)/net/sf/saxon/Saxon-HE/12.10/Saxon-HE-12.10.jar \
		&& curl -fsSO $(MAVEN)/org/xmlresolver/xmlresolver/5.3.3/xmlresolver-5.3.3.jar
	cd tools/saxon && printf '%s  %s\n' \
		b571af282f25d7301059f788b9a149aab8b5cdc14ef3d212dc5425d3dcbb9a97 Saxon-HE-12.10.jar \
		1fe4d5b92f708dcdb82dbce12919e0171e6b5ca62c6dca6220483625098feb5f xmlresolver-5.3.3.jar | shasum -a 256 -c

graph-site:
	bin/silkpage graph "$(GRAPH)"

test-graph-site:
	python3 tests/graph-site/test_graph_site.py

code-to-commit:
	bin/silkpage commit

test-code-to-commit:
	python3 tests/code-to-commit/test_code_to_commit.py

# ── Delivery to WordPress (executed by singine) ───────────────────────────────
# silkpage produces the content; `singine wp` runs WordPress and places it.
#   make wp-deliver                      build dist/website, publish at /silkpage/
#   make wp-deliver-dir SRC=www/lutino.io WP_PATH=lutino

WP_PATH ?= silkpage

wp-deliver:
	./build.sh
	singine wp publish dist/website --path $(WP_PATH)

wp-deliver-dir:
	@test -n "$(SRC)" || { echo "usage: make wp-deliver-dir SRC=<html dir> [WP_PATH=name]"; exit 1; }
	singine wp publish $(SRC) --path $(WP_PATH)
