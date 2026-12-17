#!/usr/bin/env bash
# build.sh — SilkPage website build script
# Invokes XML Calabash 1.5.7 (XProc 1.0, Norman Walsh) with build.xpl.
#
# Phase 1 (Calabash/Saxon 12 HE):
#   layout.xml → autolayout.xml  via tools/docbook-xsl/website/autolayout.xsl
#
# Phase 2 (Calabash p:exec → Saxon 6.5.3):
#   index.xml + the site's src/xsl/config.xsl → dist/website/ (chunked HTML)
#   Uses com.nwalsh.saxon.Website extension functions — requires Saxon 6.5.3.
#
# Phase 3 (this script):
#   CSS, images, RDF files, and the XML source of each page (every page links to it).
#
# Needs tools/calabash and tools/docbook-xsl: make website-tools
#
# Usage:
#   ./build.sh                          # www/silkpage.markupware.com → dist/website
#   ./build.sh --site DIR [--out DIR]   # another site (default out: dist/sites/PARENT/NAME)
#   ./build.sh --theme NAME             # build with another theme than the site's own
#   ./build.sh --dry-run                # print java invocation without running it
#
# A site keeps its sources in src/xml/en/ (as in www/), or at its top (as in
# site/). build.properties names its theme (silkpage.adapt.xsl.theme and
# silkpage.adapt.css.theme; without them, ala with phenix), from core/src/xsl/
# and core/src/css/. src/xsl/config.xsl customises it; a site without one uses
# that of the site of the same name in www/. Only the default site has its
# autolayout.xml written back; otherwise sources are read, never written.
set -euo pipefail

REPO="$(cd "$(dirname "$0")"; pwd)"
SITE="" OUTPUT="" THEME="" DRY_RUN=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --site) SITE="${2:?--site needs a directory}"; shift 2 ;;
    --out)  OUTPUT="${2:?--out needs a directory}"; shift 2 ;;
    --theme) THEME="${2:?--theme needs a name}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) echo "ERROR: unknown option: $1" >&2; exit 2 ;;
  esac
done

FRESH=""          # an output directory this script chose, which it may empty
if [[ -z "$SITE" ]]; then
  DEFAULT_SITE=1
  SITE="$REPO/www/silkpage.markupware.com"
  OUTPUT="${OUTPUT:-$REPO/dist/website}"
else
  DEFAULT_SITE=""
  SITE="$(cd "$SITE"; pwd)"
  if [[ -z "$OUTPUT" ]]; then
    OUTPUT="$REPO/dist/sites/$(basename "$(dirname "$SITE")")/$(basename "$SITE")"
    FRESH=1
  fi
fi
if [[ -f "$SITE/src/xml/en/layout.xml" ]]; then
  XML="$SITE/src/xml/en" CSS="$SITE/src/css"
else
  XML="$SITE" CSS="$SITE/css"
fi
property() { sed -n "s/^$1: *//p" "$SITE/build.properties" 2>/dev/null || true; }
CSS_THEME="$(property silkpage.adapt.css.theme)"
CSS_THEME="${CSS_THEME:-phenix}"
if [[ -n "$THEME" ]]; then       # the older XSL themes share phenix
  CSS_THEME="$THEME"
  [[ -f "$REPO/core/src/css/$THEME/main.css" ]] || CSS_THEME=phenix
else
  THEME="$(property silkpage.adapt.xsl.theme)"
  THEME="${THEME:-ala}"
fi
CONFIG=""
for f in "$REPO/www/$(basename "$SITE")/src/xsl" "$SITE/src/xsl"; do
  [[ -f "$f/config.xsl" ]] && CONFIG="$f"
done
STYLESHEET="$REPO/core/src/xsl/$THEME/chunk.xsl"
GLOSSARY="$REPO/templates/site/default/src/xml/en/glossary.xml"
[[ -f "$XML/glossary.xml" ]] && GLOSSARY="$XML/glossary.xml"
JLIB="$REPO/core/share/lib/java"
CALAB_DIR="$REPO/tools/calabash"

# Calabash 1.5.7 — xmlcalabash-1.5.7-120.jar + lib/Saxon-HE-12.3.jar, etc.
CALABASH_JAR="$CALAB_DIR/xmlcalabash-1.5.7-120.jar"
CALABASH_LIBS="$CALAB_DIR/lib"

SAXON653="$JLIB/saxon-6_5_3.jar"
RESOLVER="$JLIB/resolver-1_0.jar"

CATALOG="$REPO/core/cfg/catalog-resolved.xml"

# ── Build Calabash classpath (main jar + all jars in lib/) ──────────────────

CALABASH_CP="$CALABASH_JAR"
for jar in "$CALABASH_LIBS"/*.jar; do
  CALABASH_CP="$CALABASH_CP:$jar"
done

# ── Preflight checks ────────────────────────────────────────────────────────

for f in "$CALABASH_JAR" "$SAXON653" "$RESOLVER" "$CATALOG" \
          "$XML/layout.xml" "$XML/index.xml" \
          "$STYLESHEET" \
          "$REPO/tools/docbook-xsl/website/autolayout.xsl"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: required file not found: $f" >&2
    case "$f" in "$REPO/tools/"*) echo "       run: make website-tools" >&2 ;; esac
    exit 1
  fi
done

# Everything is made in WORK, so a failed build leaves the old site in place.
WORK="$(mktemp -d "${TMPDIR:-/tmp}/silkpage.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/xml" "$WORK/out"
if [[ -n "$CONFIG" ]]; then
  # config.xsl imports a theme by name; make that the chosen one
  cp -R "$CONFIG" "$WORK/xsl"
  sed "s#/src/xsl/[a-z0-9]*/chunk.xsl#/src/xsl/$THEME/chunk.xsl#" "$CONFIG/config.xsl" > "$WORK/xsl/config.xsl"
  STYLESHEET="$WORK/xsl/config.xsl"
fi
(cd "$XML" && find . \( -name '*.xml' -o -name '*.rdf' \) -print0 | tar -cf - --null -T -) | tar -xf - -C "$WORK/xml"

# ── Invocation ──────────────────────────────────────────────────────────────

CMD=(
  java
    -cp "$CALABASH_CP"
    -Dxml.catalog.files="$CATALOG"
    com.xmlcalabash.drivers.Main
    "$REPO/build.xpl"
    "layout=$WORK/xml/layout.xml"
    "autolayout=$WORK/xml/autolayout.xml"
    "saxon653=$SAXON653"
    "resolver=$RESOLVER"
    "catalog=$CATALOG"
    "source=$WORK/xml/index.xml"
    "stylesheet=$STYLESHEET"
    "output-root=$WORK/out/"
    "glossary=$GLOSSARY"
)

if [[ -n "$DRY_RUN" ]]; then
  echo "DRY RUN — command that would be executed:"
  printf '  %s\n' "${CMD[@]}"
  exit 0
fi

echo "── SilkPage build ──────────────────────────────────────────────────────"
echo "  REPO:    $REPO"
echo "  SITE:    $SITE"
echo "  THEME:   $THEME (XSLT), $CSS_THEME (CSS)"
echo "  OUTPUT:  $OUTPUT"
echo "────────────────────────────────────────────────────────────────────────"

# from WORK, because the stylesheets write website.database.xml to the current directory
(cd "$WORK" && "${CMD[@]}")
[[ -f "$WORK/out/index.html" ]] || { echo "ERROR: no index.html was made" >&2; exit 1; }

# ── CSS, images, XML and RDF sources ────────────────────────────────────────
# The site's own files win over the theme's and the template's.

cd "$WORK/out"
mkdir -p css img
cp -R "$REPO/core/src/css/$CSS_THEME" css/
cp -R "$REPO/templates/site/default/img/." img/
[[ -d "$CSS" ]] && cp -R "$CSS/." css/
[[ -d "$SITE/img" ]] && cp -R "$SITE/img/." img/

# The stylesheet that layout.xml names is written for phenix. Other themes have
# the site's additions in THEME.css next to it, if there are any.
sed -n 's/.*<style src="\([^"]*\)".*/\1/p' "$XML/layout.xml" | while read -r style; do
  [[ "$CSS_THEME" = phenix && -f "$style" ]] && continue
  own=""
  [[ -f "css/$CSS_THEME.css" ]] && own="@import url($CSS_THEME.css);"
  printf '@import url(%s/main.css);\n%s\n' "$CSS_THEME" "$own" > "$style"
done

{ grep -o '<\(toc\|tocentry\|notoc\) page="[^"]*"' "$XML/layout.xml" | cut -d'"' -f2
  (cd "$XML" && find . -name '*.rdf' -o -name '*.rdf.xml'); } | while read -r file; do
  mkdir -p "$(dirname "$file")"
  cp "$XML/$file" "$file"
done

cd "$REPO"
[[ -n "$FRESH" ]] && rm -rf "$OUTPUT"
mkdir -p "$OUTPUT"
cp -R "$WORK/out/." "$OUTPUT/"
[[ -n "$DEFAULT_SITE" ]] && cp "$WORK/xml/autolayout.xml" "$XML/autolayout.xml"

echo "────────────────────────────────────────────────────────────────────────"
echo "  Done — output in $OUTPUT"
