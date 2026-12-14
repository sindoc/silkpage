# file-review (parked)

Templates for the singine file-review site: `singine review build` writes
`layout.xml` plus one `<webpage>` per queue (DocBook sections, with a
`<sidebar>` of metadata per file); `site.xsl` renders them to static HTML.

    xsltproc --stringparam out "$OUT" templates/file-review/site.xsl "$SRC/layout.xml"
    cp templates/file-review/review.css templates/file-review/review.js "$OUT/"

This branch is parked and is not meant to be merged. The singine side lives
on singine's `feat/review-site` branch.
