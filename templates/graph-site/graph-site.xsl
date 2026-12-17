<?xml version="1.0" encoding="UTF-8"?>
<!-- graph-site.xsl: how SilkPage XML becomes a website. XSLT 3.0, run by Saxon.

     This one file holds everything: for each DocBook pattern its HTML, and next
     to it the CSS and JavaScript that go with that HTML. To change how something
     looks or behaves, find its pattern in part 1 and edit it there.

       <xsl:template match="PATTERN">   the XML that is matched, and its HTML
       <sp:css for="PATTERN">           the styles of that HTML
       <sp:js for="PATTERN">            its behaviour, if it has any

     The build collects all sp:css into graph-site.css and all sp:js into
     graph-site.js, in the order they stand here.

       silkpage patterns                list every pattern with its HTML, CSS and JavaScript
       silkpage graph GRAPH [OUT]       build a site
       make test-graph-site             check the result

     Part 1  DocBook patterns: blocks, then inlines
     Part 2  the page around them: header, navigation, a graph node, All pages
     Part 3  machinery: addresses, files, the list of patterns

     Input is what `singine logseq export-docbook` writes: layout.xml (the
     source document), graph.xml and pages/*.xml. An element that no pattern
     matches stops the build, so nothing is lost unnoticed. -->
<xsl:stylesheet version="3.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:db="http://docbook.org/ns/docbook"
    xmlns:xlink="http://www.w3.org/1999/xlink" xmlns:sp="https://silkpage.markupware.com/ns/pattern"
    exclude-result-prefixes="#all" expand-text="yes">

  <xsl:output method="html" html-version="5" encoding="UTF-8" indent="no" include-content-type="no"/>
  <xsl:strip-space elements="webpage head sidebar db:section db:itemizedlist db:orderedlist db:variablelist
    db:varlistentry db:listitem db:simplelist db:informaltable db:tgroup db:thead db:tbody db:row db:blockquote"/>

  <sp:css for="every page">
* { box-sizing: border-box; }
body { margin: 0; background: var(--lutino-white); color: var(--color-text); font: var(--font-base)/1.6 var(--font-main); display: grid; grid-template: "header header" auto "nav page" 1fr / 17rem minmax(0, 1fr); min-height: 100vh; }
a { color: var(--lutino-coral-dark); text-underline-offset: .2em; }
code { font-family: var(--font-mono); font-size: .86em; overflow-wrap: anywhere; }
:focus-visible { outline: 3px solid var(--lutino-blurple); outline-offset: 2px; }
[hidden] { display: none !important; }
  </sp:css>

  <sp:js for="every page"><![CDATA[
// Everything is read from the HTML; without this script the pages are complete.
'use strict';

function each(selector, make) {
  if (typeof document !== 'undefined') document.querySelectorAll(selector).forEach(make);
}
]]></sp:js>


  <!-- ════════════════════════════ Part 1: DocBook patterns ════════════════════════════ -->

  <!-- ── blocks ── -->

  <xsl:template match="db:section">
    <section class="topic" id="{@xml:id}"><xsl:apply-templates/></section>
  </xsl:template>
  <sp:css for="db:section">
.topic { margin-top: var(--space-lg); }
  </sp:css>

  <!-- h2 in a section, h3 in a section inside it, and so on; h1 is the page title -->
  <xsl:template match="db:section/db:title">
    <xsl:element name="h{min((count(ancestor::db:section) + 1, 6))}"><xsl:apply-templates/></xsl:element>
  </xsl:template>
  <sp:css for="db:section/db:title">
h2, h3, h4, h5, h6 { line-height: 1.3; margin: 0 0 var(--space-sm); text-wrap: balance; }
h2 { font-size: 1.35rem; }
h3 { font-size: 1.12rem; }
h4, h5, h6 { font-size: 1rem; }
  </sp:css>

  <!-- a heading inside a list, where DocBook allows no section -->
  <xsl:template match="db:bridgehead">
    <xsl:element name="h{min((count(ancestor::db:section) + 2, 6))}"><xsl:apply-templates/></xsl:element>
  </xsl:template>

  <xsl:template match="db:para">
    <p><xsl:apply-templates/></p>
  </xsl:template>
  <sp:css for="db:para">
p, .page-body li, .definitions dd { max-width: 44rem; }
p { margin: 0 0 var(--space-md); }
  </sp:css>

  <xsl:template match="db:para[not(node())]"/>

  <!-- an item's first paragraph is the item's own text -->
  <xsl:template match="db:listitem/*[1][self::db:para]" priority="2">
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="db:itemizedlist">
    <ul class="outline"><xsl:apply-templates/></ul>
  </xsl:template>

  <xsl:template match="db:orderedlist">
    <ol class="steps"><xsl:apply-templates/></ol>
  </xsl:template>
  <sp:css for="db:itemizedlist | db:orderedlist">
.outline, .steps { margin: 0 0 var(--space-md); padding-left: 1.4rem; }
.outline li, .steps li { margin-bottom: var(--space-xs); }
.outline li::marker { color: var(--lutino-coral); }
li &gt; .outline, li &gt; .steps { margin: var(--space-xs) 0 0; }
  </sp:css>

  <xsl:template match="db:listitem">
    <li><xsl:apply-templates/></li>
  </xsl:template>

  <!-- a row of links to other pages -->
  <xsl:template match="db:simplelist">
    <ul class="page-links"><xsl:apply-templates/></ul>
  </xsl:template>
  <sp:css for="db:simplelist">
.page-links { list-style: none; display: flex; flex-wrap: wrap; gap: var(--space-xs) var(--space-lg); margin: 0 0 var(--space-md); padding: 0; }
  </sp:css>

  <xsl:template match="db:member">
    <li><xsl:apply-templates/></li>
  </xsl:template>

  <xsl:template match="db:variablelist">
    <dl class="definitions"><xsl:apply-templates/></dl>
  </xsl:template>
  <sp:css for="db:variablelist">
.definitions { margin: 0 0 var(--space-md); }
.definitions dt { font-weight: 700; }
.definitions dd { margin: 0 0 var(--space-sm) 1.4rem; }
  </sp:css>

  <!-- the Logseq page properties, above the text -->
  <xsl:template match="db:variablelist[@role = 'page-facts']">
    <dl class="page-facts"><xsl:apply-templates/></dl>
  </xsl:template>
  <sp:css for="db:variablelist[@role = 'page-facts']">
.page-facts { display: grid; grid-template-columns: max-content minmax(0, 1fr); gap: var(--space-xs) var(--space-md); margin: 0 0 var(--space-lg); padding: var(--space-md); background: var(--lutino-stone-tint); font-size: .94rem; }
.page-facts dt { font-weight: 700; }
.page-facts dd { margin: 0; overflow-wrap: anywhere; }
  </sp:css>

  <xsl:template match="db:varlistentry">
    <dt><xsl:apply-templates select="db:term/node()"/></dt>
    <dd><xsl:apply-templates select="db:listitem/node()"/></dd>
  </xsl:template>

  <xsl:template match="db:informaltable">
    <div class="data-table"><table><xsl:apply-templates select="db:tgroup/*"/></table></div>
  </xsl:template>
  <sp:css for="db:informaltable">
.data-table { overflow-x: auto; margin: 0 0 var(--space-md); }
.data-table table { border-collapse: collapse; width: 100%; font-size: .94rem; font-variant-numeric: tabular-nums; }
.data-table th, .data-table td { text-align: start; vertical-align: top; padding: .5rem var(--space-md) .5rem 0; border-bottom: var(--border-thin); min-width: 5rem; }
  </sp:css>

  <xsl:template match="db:thead">
    <thead><xsl:apply-templates/></thead>
  </xsl:template>

  <xsl:template match="db:tbody">
    <tbody><xsl:apply-templates/></tbody>
  </xsl:template>

  <xsl:template match="db:row">
    <tr><xsl:apply-templates/></tr>
  </xsl:template>

  <!-- dir="auto": a cell may hold Persian or Arabic -->
  <xsl:template match="db:entry">
    <td dir="auto"><xsl:apply-templates/></td>
  </xsl:template>

  <xsl:template match="db:thead/db:row/db:entry">
    <th scope="col" dir="auto"><xsl:apply-templates/></th>
  </xsl:template>

  <xsl:template match="db:programlisting">
    <figure class="code-block">
      <xsl:where-populated><figcaption>{@language}</figcaption></xsl:where-populated>
      <pre><code>{.}</code></pre>
    </figure>
  </xsl:template>
  <sp:css for="db:programlisting">
.code-block { position: relative; margin: 0 0 var(--space-md); background: var(--lutino-stone-tint); }
.code-block figcaption { padding: var(--space-sm) var(--space-md) 0; font-size: .86rem; color: var(--lutino-black); }
.code-block pre { margin: 0; padding: var(--space-md); overflow-x: auto; line-height: 1.45; }
.code-block code { overflow-wrap: normal; }
.copy-code { position: absolute; top: var(--space-xs); right: var(--space-xs); font: inherit; font-size: .86rem; color: inherit; background: var(--lutino-white); border: 1px solid var(--lutino-grey); border-radius: var(--radius-sm); padding: .15rem .5rem; cursor: pointer; }
.copy-code:hover { border-color: var(--lutino-black); }
  </sp:css>
  <sp:js for="db:programlisting"><![CDATA[
function copyButton(block) {
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'copy-code';
  button.textContent = 'Copy';
  button.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(block.querySelector('code').textContent);
      button.textContent = 'Copied';
    } catch {
      button.textContent = 'Could not copy';
    }
    setTimeout(() => { button.textContent = 'Copy'; }, 2000);
  });
  block.append(button);
}

each('.code-block', copyButton);
]]></sp:js>

  <xsl:template match="db:blockquote">
    <blockquote><xsl:apply-templates/></blockquote>
  </xsl:template>
  <sp:css for="db:blockquote">
blockquote { margin: 0 0 var(--space-md); padding-left: var(--space-md); border-left: 3px solid var(--lutino-metal); }
  </sp:css>

  <!-- ── inlines ── -->

  <!-- a link to another page of the graph; $root leads from this page to the site's root -->
  <xsl:template match="db:olink">
    <xsl:param name="root" tunnel="yes"/>
    <a class="page-ref" href="{$root || sp:address('pages/' || @targetdoc || '.xml')}"><xsl:apply-templates/></a>
  </xsl:template>
  <sp:css for="db:olink">
.page-ref { text-decoration-thickness: 1px; }
  </sp:css>

  <!-- a Logseq #tag that has a page, and one that has none -->
  <xsl:template match="db:olink[@role = 'tag']">
    <xsl:param name="root" tunnel="yes"/>
    <a class="tag" href="{$root || sp:address('pages/' || @targetdoc || '.xml')}"><xsl:apply-templates/></a>
  </xsl:template>

  <xsl:template match="db:phrase[@role = 'tag']">
    <span class="tag"><xsl:apply-templates/></span>
  </xsl:template>
  <sp:css for="db:olink[@role = 'tag'] | db:phrase[@role = 'tag']">
.tag { padding: .05rem .4rem; border-radius: var(--radius-sm); background: var(--lutino-coral-tint-s); color: var(--lutino-coral-dark); font-size: .9em; text-decoration: none; }
  </sp:css>

  <!-- a [[link]] to a page that does not exist or is not public -->
  <xsl:template match="db:phrase[@role = 'missing-page']">
    <span class="missing-page" title="This page is not published"><xsl:apply-templates/></span>
  </xsl:template>
  <sp:css for="db:phrase[@role = 'missing-page']">
.missing-page { text-decoration: underline dotted var(--lutino-grey); text-underline-offset: .2em; }
  </sp:css>

  <xsl:template match="db:link">
    <a href="{@xlink:href}"><xsl:apply-templates/></a>
  </xsl:template>

  <xsl:template match="db:literal">
    <code><xsl:apply-templates/></code>
  </xsl:template>

  <xsl:template match="db:emphasis">
    <em><xsl:apply-templates/></em>
  </xsl:template>

  <xsl:template match="db:emphasis[@role = 'strong']">
    <strong><xsl:apply-templates/></strong>
  </xsl:template>

  <!-- anything else: add a pattern for it above -->
  <xsl:template match="*" priority="-1">
    <xsl:message terminate="yes">graph-site.xsl has no pattern for {name()} in page "{root()/webpage/@id}"</xsl:message>
  </xsl:template>


  <!-- ════════════════════════════ Part 2: the page around them ════════════════════════════ -->

  <!-- ── the frame of every page: header, $body, navigation ── -->
  <xsl:template name="page">
    <xsl:param name="page" as="xs:string"/>
    <xsl:param name="title" as="xs:string"/>
    <xsl:param name="summary" as="xs:string?"/>
    <xsl:param name="body" as="node()*"/>
    <xsl:param name="root" as="xs:string" tunnel="yes"/>
    <html lang="en">
      <head>
        <meta charset="UTF-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <title>{string-join(distinct-values(($title, $site)), ' - ')}</title>
        <xsl:if test="$summary"><meta name="description" content="{$summary}"/></xsl:if>
        <link rel="stylesheet" href="{$root}tokens.css"/>
        <link rel="stylesheet" href="{$root}graph-site.css"/>
        <script src="{$root}graph-site.js" defer="defer"/>
      </head>
      <body>
        <header class="site-header">
          <a class="site-title" href="{$root}index.html">{$site}</a>
          <a class="all-pages-link" href="{$root || sp:address('graph.xml')}">
            <xsl:if test="$page = 'graph.xml'"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if>
            <xsl:text>All pages</xsl:text>
          </a>
        </header>
        <main class="page"><xsl:sequence select="$body"/></main>
        <xsl:where-populated>
          <nav class="site-nav" aria-label="Site">
            <xsl:where-populated>
              <ul>
                <xsl:apply-templates select="$layout/toc/tocentry[@page != 'graph.xml']" mode="nav">
                  <xsl:with-param name="page" select="$page" tunnel="yes"/>
                </xsl:apply-templates>
              </ul>
            </xsl:where-populated>
          </nav>
        </xsl:where-populated>
      </body>
    </html>
  </xsl:template>
  <sp:css for="the frame">
.site-header { grid-area: header; display: flex; flex-wrap: wrap; justify-content: space-between; gap: var(--space-sm) var(--space-lg); padding: var(--space-md) var(--space-lg); border-bottom: var(--border-thin); }
.site-title { font-weight: 700; text-decoration: none; color: inherit; }
.all-pages-link { color: inherit; }
.site-nav { grid-area: nav; padding: var(--space-lg) var(--space-md) var(--space-lg) var(--space-lg); background: var(--lutino-stone-tint); font-size: .94rem; }
.site-nav ul { list-style: none; margin: 0; padding: 0; }
.site-nav ul ul { padding-left: var(--space-md); }
.site-nav a { display: block; padding: .3rem 0; line-height: 1.35; color: inherit; text-decoration: none; overflow-wrap: anywhere; }
.site-nav a:hover { text-decoration: underline; }
.site-nav a[aria-current] { font-weight: 700; color: var(--lutino-coral-dark); }
.page { grid-area: page; width: 100%; max-width: 60rem; padding: var(--space-lg) var(--space-xl) var(--space-xxl); }
  </sp:css>

  <!-- navigation follows the order of layout.xml; an entry shows the entries
       below it when it is, or holds, the current page -->
  <xsl:template match="tocentry" mode="nav">
    <xsl:param name="page" tunnel="yes"/>
    <xsl:param name="root" tunnel="yes"/>
    <li>
      <a href="{$root || sp:address(@page)}">
        <xsl:if test="@page = $page"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if>
        <xsl:text>{key('node', sp:id(@page), $graph)/@short}</xsl:text>
      </a>
      <xsl:if test="tocentry and descendant-or-self::tocentry/@page = $page">
        <ul><xsl:apply-templates select="tocentry" mode="nav"/></ul>
      </xsl:if>
    </li>
  </xsl:template>

  <!-- ── one node of the graph ── -->
  <xsl:template match="webpage">
    <xsl:variable name="page" select="'pages/' || @id || '.xml'"/>
    <xsl:variable name="root" select="sp:root($page)"/>
    <xsl:variable name="content" select="* except (head, sidebar)"/>
    <xsl:variable name="from" select="key('node', key('edge-to', @id, $graph)/@from, $graph)"/>
    <xsl:call-template name="page">
      <xsl:with-param name="page" select="$page"/>
      <xsl:with-param name="root" select="$root" tunnel="yes"/>
      <xsl:with-param name="title" select="head/title"/>
      <xsl:with-param name="summary" select="head/summary"/>
      <xsl:with-param name="body">
        <!-- the namespaces above the page, "A / B /"; those that are pages are links -->
        <xsl:variable name="names" select="tokenize(head/title, '/')"/>
        <xsl:if test="count($names) gt 1">
          <nav class="page-path" aria-label="Path">
            <xsl:for-each select="1 to count($names) - 1">
              <xsl:variable name="above" select="key('titled', string-join($names[position() le current()], '/'), $graph)[1]"/>
              <xsl:choose>
                <xsl:when test="$above"><a href="{$root || sp:address('pages/' || $above/@id || '.xml')}">{$names[current()]}</a></xsl:when>
                <xsl:otherwise>{$names[current()]}</xsl:otherwise>
              </xsl:choose>
              <xsl:text> / </xsl:text>
            </xsl:for-each>
          </nav>
        </xsl:if>
        <h1 class="page-title">{head/titleabbrev}</h1>
        <xsl:apply-templates select="sidebar/*"><xsl:with-param name="root" select="$root" tunnel="yes"/></xsl:apply-templates>
        <div class="page-body">
          <xsl:apply-templates select="$content"><xsl:with-param name="root" select="$root" tunnel="yes"/></xsl:apply-templates>
          <xsl:if test="empty($content)"><p>Nothing is written here yet.</p></xsl:if>
        </div>
        <xsl:if test="$from">
          <section class="linked-from">
            <h2>Linked from</h2>
            <ul class="page-links">
              <xsl:for-each select="$from"><li><xsl:sequence select="sp:node-link(., $root)"/></li></xsl:for-each>
            </ul>
          </section>
        </xsl:if>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <sp:css for="webpage">
.page-path { font-size: .94rem; margin-bottom: var(--space-xs); }
.page-title { font-size: 2rem; line-height: 1.2; margin: 0 0 var(--space-md); text-wrap: balance; }
.page-body &gt; :first-child { margin-top: 0; }
.linked-from { margin-top: var(--space-xl); padding-top: var(--space-md); border-top: var(--border-thin); }
  </sp:css>

  <!-- ── All pages: the filter, the map and the list, from graph.xml ── -->
  <xsl:template match="graph">
    <xsl:variable name="root" select="sp:root('graph.xml')"/>
    <xsl:call-template name="page">
      <xsl:with-param name="page" select="'graph.xml'"/>
      <xsl:with-param name="root" select="$root" tunnel="yes"/>
      <xsl:with-param name="title" select="'All pages'"/>
      <xsl:with-param name="body">
        <h1 class="page-title">All pages</h1>
        <p>{count(node)} pages, {count(edge)} links between them.</p>
        <p class="page-filter" hidden="hidden"><label for="page-filter">Filter by name or code</label><input id="page-filter" type="search" autocomplete="off"/><output for="page-filter"/></p>
        <figure class="page-map" hidden="hidden"/>
        <ul class="page-list">
          <xsl:for-each select="node">
            <li class="page-entry" id="{@id}" data-links="{key('edge-from', @id)/@to}">
              <xsl:sequence select="sp:node-link(., $root)"/>
              <xsl:if test="@code"><xsl:text> </xsl:text><code>{@code}</code></xsl:if>
            </li>
          </xsl:for-each>
        </ul>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <sp:css for="graph">
.page-filter { display: flex; flex-wrap: wrap; align-items: center; gap: var(--space-sm); }
.page-filter input { font: inherit; padding: .4rem .6rem; border: 1px solid var(--lutino-grey); border-radius: var(--radius-sm); min-width: 14rem; }
.page-map { margin: 0 0 var(--space-lg); border: var(--border-thin); }
.page-map svg { display: block; width: 100%; height: auto; }
.page-list { list-style: none; margin: 0; padding: 0; columns: 22rem; column-gap: var(--space-lg); }
.page-entry { break-inside: avoid; padding: .25rem 0; overflow-wrap: anywhere; }
.map-link { stroke: var(--lutino-metal); stroke-width: 1; }
.map-node circle { fill: var(--lutino-coral-dark); }
.map-label { font-size: 15px; fill: var(--color-text); paint-order: stroke; stroke: var(--lutino-white); stroke-width: 4px; pointer-events: none; visibility: hidden; }
.map-label.hub, .map-label.near { visibility: visible; }
.focused .map-label.hub:not(.near) { visibility: hidden; }
.focused .map-node:not(.near) { opacity: .2; }
.focused .map-link:not(.near) { opacity: .25; }
.map-link.near { stroke: var(--lutino-coral-dark); }
  </sp:css>
  <sp:js for="graph"><![CDATA[
// Place nodes by pulling linked ones together and pushing the rest apart.
// links: [[from, to]] as indexes. Same input, same picture. Returns [[x, y]]
// inside width by height, with `margin` left free.
function layoutMap(count, links, width, height, margin) {
  const ideal = Math.sqrt((width * height) / Math.max(count, 1));
  const at = Array.from({ length: count }, (_, i) => {
    const angle = i * 2.399963, r = ideal * Math.sqrt(i + 0.5) / 2; // sunflower spiral
    return [Math.cos(angle) * r * 1.5, Math.sin(angle) * r];
  });
  const rounds = 400;
  for (let round = 0; round < rounds; round++) {
    const move = at.map(([x, y]) => [-x * 0.03, -y * 0.06]);        // towards the middle
    const pull = (i, j, force) => {
      const dx = at[i][0] - at[j][0], dy = at[i][1] - at[j][1];
      const d = Math.max(Math.hypot(dx, dy), 1), f = force(d) / d;
      move[i][0] += dx * f; move[i][1] += dy * f;
      move[j][0] -= dx * f; move[j][1] -= dy * f;
    };
    for (let i = 0; i < count; i++) for (let j = i + 1; j < count; j++) pull(i, j, d => ideal * ideal / d);
    for (const [from, to] of links) pull(from, to, d => -d * d / (ideal * 4));
    const limit = ideal * (1 - round / rounds);
    move.forEach(([x, y], i) => {
      const d = Math.max(Math.hypot(x, y), 1e-9), step = Math.min(d, limit) / d;
      at[i][0] += x * step; at[i][1] += y * step;
    });
  }
  // Half true position, half rank along the axis: opens up the crowded middle
  // and keeps a far-off node from squeezing the rest together.
  const fit = (axis, size) => {
    const values = at.map(p => p[axis]), low = Math.min(...values), span = Math.max(...values) - low;
    const rank = [];
    at.map((_, i) => i).sort((a, b) => values[a] - values[b]).forEach((i, place) => { rank[i] = place / (count - 1); });
    at.forEach((p, i) => {
      p[axis] = span ? margin + ((values[i] - low) / span * 0.4 + rank[i] * 0.6) * (size - 2 * margin) : size / 2;
    });
  };
  if (count) { fit(0, width); fit(1, height); }
  return at;
}

function svg(name, attributes, parent) {
  const element = document.createElementNS('http://www.w3.org/2000/svg', name);
  for (const key in attributes) element.setAttribute(key, attributes[key]);
  if (parent) parent.append(element);
  return element;
}

function drawMap(figure, entries) {
  const links = [], seen = new Set(), order = new Map(entries.map((entry, i) => [entry.id, i]));
  entries.forEach((entry, i) => {
    for (const id of entry.dataset.links.split(' ')) {
      const j = order.get(id), pair = [Math.min(i, j), Math.max(i, j)].join();
      if (j !== undefined && !seen.has(pair)) { seen.add(pair); links.push([i, j]); }
    }
  });
  const near = entries.map((_, i) => new Set([i]));
  links.forEach(([a, b]) => { near[a].add(b); near[b].add(a); });
  const drawn = entries.map((_, i) => i).filter(i => near[i].size > 1);   // a page without links is in the list only
  const spot = new Map(drawn.map((i, n) => [i, n]));
  const width = 1000, height = 680;
  const at = layoutMap(drawn.length, links.map(pair => pair.map(i => spot.get(i))), width, height, 60);

  // the list below has the same links, so the map stays out of the tab order
  const picture = svg('svg', { viewBox: `0 0 ${width} ${height}`, 'aria-hidden': 'true' });
  const lines = links.map(([a, b]) => {
    const [x1, y1] = at[spot.get(a)], [x2, y2] = at[spot.get(b)];
    return svg('line', { class: 'map-link', x1, y1, x2, y2 }, picture);
  });
  const nodes = new Map(), labels = new Map();

  function focus(chosen) {
    picture.classList.toggle('focused', chosen !== null);
    for (const layer of [nodes, labels]) layer.forEach((part, i) => part.classList.toggle('near', chosen !== null && chosen.has(i)));
  }
  function focusLinks(i) {
    lines.forEach((line, n) => line.classList.toggle('near', links[n].includes(i)));
  }

  for (const i of drawn) {
    const [x, y] = at[spot.get(i)], anchor = entries[i].querySelector('.page-ref');
    const node = svg('a', { class: 'map-node', href: anchor.getAttribute('href'), tabindex: '-1' }, picture);
    const r = 3 + Math.sqrt(near[i].size) * 1.6;
    svg('circle', { cx: x, cy: y, r }, node);
    node.addEventListener('pointerenter', () => { focus(near[i]); focusLinks(i); });
    node.addEventListener('pointerleave', () => { focus(picture.filtered || null); focusLinks(-1); });
    nodes.set(i, node);
  }

  // labels lie on top; the best-linked pages keep theirs if there is room for it
  const taken = [];
  for (const i of drawn.slice().sort((a, b) => near[b].size - near[a].size)) {
    const [x, y] = at[spot.get(i)], gap = 7 + Math.sqrt(near[i].size) * 1.6;
    const text = entries[i].querySelector('.page-ref').textContent.split('/').pop();
    const length = text.length * 8.5, left = x > width * 0.65;
    const label = svg('text', { class: 'map-label', x: left ? x - gap : x + gap, y: y + 5, 'text-anchor': left ? 'end' : 'start' }, picture);
    label.textContent = text;
    const box = [left ? x - gap - length : x - gap, y - 12, left ? x + gap : x + gap + length, y + 12];
    if (taken.length < 14 && !taken.some(b => box[0] < b[2] && b[0] < box[2] && box[1] < b[3] && b[1] < box[3])) {
      taken.push(box);
      label.classList.add('hub');
    }
    labels.set(i, label);
  }
  figure.append(picture);
  figure.hidden = false;
  return chosen => { picture.filtered = chosen; focus(chosen); };
}

function allPages(list) {
  const entries = [...list.querySelectorAll('.page-entry')];
  const showOnMap = drawMap(document.querySelector('.page-map'), entries);
  const filter = document.querySelector('.page-filter');
  const input = filter.querySelector('input'), output = filter.querySelector('output');
  filter.hidden = false;
  function apply() {
    const words = input.value.toLowerCase().split(/\s+/).filter(Boolean);
    const found = new Set();
    entries.forEach((entry, i) => {
      const text = entry.textContent.toLowerCase();
      entry.hidden = !words.every(word => text.includes(word));
      if (!entry.hidden) found.add(i);
    });
    output.textContent = words.length ? `${found.size} of ${entries.length}` : '';
    showOnMap(words.length ? found : null);
  }
  input.addEventListener('input', apply);
  apply();                                            // the browser may restore the text
}

each('.page-list', allPages);
]]></sp:js>

  <!-- last, so that it wins over the rules above -->
  <sp:css for="narrow screens">
@media (max-width: 52rem) {
  body { grid-template: "header" auto "page" 1fr "nav" auto / minmax(0, 1fr); }
  .site-header { padding: var(--space-md); }
  .site-nav { padding: var(--space-lg) var(--space-md); }
  .page { padding: var(--space-lg) var(--space-md); }
  .page-facts { grid-template-columns: minmax(0, 1fr); }
  .page-facts dd { margin-bottom: var(--space-sm); }
}
  </sp:css>


  <!-- ════════════════════════════ Part 3: machinery ════════════════════════════ -->

  <xsl:variable name="layout" select="/layout"/>
  <xsl:variable name="graph" select="doc(resolve-uri('graph.xml', base-uri($layout)))"/>
  <xsl:variable name="site" select="string($layout/config[@param = 'title']/@value)"/>
  <xsl:variable name="stylesheet" select="doc(static-base-uri())/*"/>

  <xsl:key name="place" match="toc | tocentry | notoc" use="@page"/>
  <xsl:key name="node" match="node" use="@id"/>
  <xsl:key name="titled" match="node" use="@title"/>
  <xsl:key name="edge-to" match="edge" use="@to"/>
  <xsl:key name="edge-from" match="edge" use="@from"/>

  <!-- one HTML file per layout entry, and the collected CSS and JavaScript -->
  <xsl:template match="/layout">
    <xsl:for-each select="toc, toc//tocentry, notoc">
      <xsl:result-document href="{iri-to-uri(sp:address(@page))}">
        <!-- a page's name may be in any script, and doc() takes a URI -->
        <xsl:apply-templates select="doc(resolve-uri(iri-to-uri(@page), base-uri(.)))/*"/>
      </xsl:result-document>
    </xsl:for-each>
    <xsl:for-each select="'css', 'js'">
      <xsl:result-document href="graph-site.{.}" method="text">
        <xsl:for-each select="$stylesheet/(sp:css | sp:js)[local-name() = current()]">
          <xsl:text>/* {@for} */&#10;{replace(., '^\s*\n|\s+$', '')}&#10;&#10;</xsl:text>
        </xsl:for-each>
      </xsl:result-document>
    </xsl:for-each>
  </xsl:template>

  <!-- 'graph.xml' or 'pages/ID.xml' to its path from the site's root;
       a tocentry's @dir is relative to its parent's -->
  <xsl:function name="sp:address" as="xs:string">
    <xsl:param name="page"/>
    <xsl:variable name="entry" select="key('place', $page, root($layout))[1]"/>
    <xsl:if test="not($entry)"><xsl:message terminate="yes">layout.xml has no entry for {$page}</xsl:message></xsl:if>
    <xsl:sequence select="string-join(($entry/ancestor-or-self::*/@dir, $entry/@filename), '/')"/>
  </xsl:function>

  <!-- from a page back to the site's root: '../' for each directory -->
  <xsl:function name="sp:root" as="xs:string">
    <xsl:param name="page"/>
    <xsl:sequence select="string-join(tokenize(sp:address($page), '/')[position() lt last()] ! '../')"/>
  </xsl:function>

  <xsl:function name="sp:id" as="xs:string">
    <xsl:param name="page"/>
    <xsl:sequence select="replace($page, '^pages/|\.xml$', '')"/>
  </xsl:function>

  <xsl:function name="sp:node-link">
    <xsl:param name="node" as="element(node)"/>
    <xsl:param name="root"/>
    <a class="page-ref" href="{$root || sp:address('pages/' || $node/@id || '.xml')}">{$node/@title}</a>
  </xsl:function>

  <!-- `silkpage patterns`: this file's patterns, read from the file itself -->
  <xsl:template name="patterns">
    <xsl:result-document method="text">
      <xsl:for-each select="$stylesheet/xsl:template[@match][not(@mode)][not(@match = ('/layout', '*'))]">
        <xsl:variable name="match" select="string(@match)"/>
        <xsl:variable name="own" select="$stylesheet/(sp:css | sp:js)[tokenize(@for, ' \| ') = $match]"/>
        <xsl:variable name="html" select="descendant::*[not(self::xsl:*) or self::xsl:element]
            ! (if (self::xsl:element) then replace(@name, '\{.*\}', '2-6') else string-join((local-name(), @class), '.'))"/>
        <xsl:variable name="rules" select="$own/self::sp:css ! tokenize(., '\n')[contains(., '{')] ! normalize-space(substring-before(., '{'))"/>
        <xsl:variable name="functions" select="$own/self::sp:js ! analyze-string(., '^function (\w+)', 'm')//*:group[@nr = '1']"/>
        <xsl:text>{$match}&#10;</xsl:text>
        <xsl:text>    HTML  {if (exists($html)) then distinct-values($html) else if (*) then 'only its text' else 'nothing'}&#10;</xsl:text>
        <xsl:if test="exists($rules)"><xsl:text>    CSS   {string-join($rules, ' · ')}&#10;</xsl:text></xsl:if>
        <xsl:if test="exists($functions)"><xsl:text>    JS    {$functions}&#10;</xsl:text></xsl:if>
      </xsl:for-each>
    </xsl:result-document>
  </xsl:template>
</xsl:stylesheet>
