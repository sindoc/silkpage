#!/bin/sh
# Build the change-lineage site: Git -> silkpage XML -> HTML in dist/change-lineage.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
out="$root/dist/change-lineage"
python3 "$here/collect.py" "${1:-$here/candidates.json}" "$out/xml"
xsltproc --stringparam out "$out" "$here/site.xsl" "$out/xml/layout.xml"
cp "$root/core/src/css/lutino/tokens.css" "$here/lineage.css" "$here/lineage.js" "$out/"
echo "$out/index.html"
