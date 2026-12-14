<?xml version="1.0" encoding="UTF-8"?>
<!--
  file-review/site.xsl - render a silkpage review *site* from its layout.xml.

  Input: a silkpage layout.xml (role="file-review"):
           layout/config[@param='title']            site title
           layout/config[@param='api']              base URL of the review API (default /api/)
           layout/config[@param='target']           filing targets: @value folder, @altval hotkey
           layout/toc/@page                         the overview <webpage> (index.xml)
           layout/toc/tocentry                      one queue per entry: @page, @dir, @filename
         and the <webpage> documents those entries point to:
           webpage/head/title, webpage/head/summary
           db:section[@role='review-item']          one file under review; @xml:id = its uuid
             db:title                               the file name
             db:mediaobject[@role=image|video|audio|document] | db:programlisting[@role='text']
                                                    | db:para[@role='no-preview']   its content
             sidebar[@role='item-metadata']         its metadata (db:variablelist), duplicate copies
                                                    (db:itemizedlist[@role='duplicates']) and the
                                                    suggestion (db:para[@role='suggestion'])

  Output: OUT/index.html and OUT/<dir>/<filename> for every queue, as clean HTML5 that loads
          /review.css and /review.js. Content URLs are emitted as data-src and loaded only
          for the file in focus.

  Run:    xsltproc - -stringparam out /abs/out/dir site.xsl layout.xml   (or: silkpage site SRC OUT)
-->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    xmlns:db="http://docbook.org/ns/docbook"
    xmlns:xlink="http://www.w3.org/1999/xlink"
    extension-element-prefixes="exsl"
    exclude-result-prefixes="db xlink exsl">

  <xsl:output method="html" encoding="UTF-8" indent="yes" doctype-system="about:legacy-compat"/>

  <xsl:param name="out" select="'.'"/>

  <xsl:variable name="layout" select="/layout"/>
  <xsl:variable name="title" select="/layout/config[@param='title']/@value"/>
  <xsl:variable name="api">
    <xsl:choose>
      <xsl:when test="/layout/config[@param='api']"><xsl:value-of select="/layout/config[@param='api']/@value"/></xsl:when>
      <xsl:otherwise>/api/</xsl:otherwise>
    </xsl:choose>
  </xsl:variable>
  <xsl:variable name="queues" select="/layout/toc/tocentry"/>
  <xsl:variable name="total" select="count(document($queues/@page)//db:section[@role='review-item'])"/>

  <!-- ── site ──────────────────────────────────────────────────────────── -->

  <xsl:template match="/layout">
    <exsl:document href="{$out}/index.html" method="html" encoding="UTF-8" indent="yes"
                   doctype-system="about:legacy-compat">
      <xsl:call-template name="shell">
        <xsl:with-param name="page" select="document(toc/@page)/webpage"/>
        <xsl:with-param name="kind" select="'overview'"/>
      </xsl:call-template>
    </exsl:document>
    <xsl:for-each select="$queues">
      <exsl:document href="{$out}/{@dir}/{@filename}" method="html" encoding="UTF-8" indent="yes"
                     doctype-system="about:legacy-compat">
        <xsl:call-template name="shell">
          <xsl:with-param name="page" select="document(@page)/webpage"/>
          <xsl:with-param name="kind" select="'queue'"/>
          <xsl:with-param name="entry" select="."/>
        </xsl:call-template>
      </exsl:document>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="href">
    <xsl:param name="entry"/>
    <xsl:value-of select="concat('/', $entry/@dir, '/', $entry/@filename)"/>
  </xsl:template>

  <!-- ── page shell ────────────────────────────────────────────────────── -->

  <xsl:template name="shell">
    <xsl:param name="page"/>
    <xsl:param name="kind"/>
    <xsl:param name="entry" select="/.."/>
    <html lang="en">
      <head>
        <meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <meta name="generator" content="SilkPage file-review"/>
        <title><xsl:value-of select="$page/head/title"/> · <xsl:value-of select="$title"/></title>
        <link rel="stylesheet" href="/review.css"/>
      </head>
      <body class="{$kind}" data-api="{$api}" data-page="{$page/@id}" data-total="{$total}">
        <xsl:if test="$entry">
          <xsl:attribute name="data-next">
            <xsl:if test="$entry/following-sibling::tocentry[1]">
              <xsl:call-template name="href"><xsl:with-param name="entry" select="$entry/following-sibling::tocentry[1]"/></xsl:call-template>
            </xsl:if>
          </xsl:attribute>
          <xsl:attribute name="data-prev">
            <xsl:if test="$entry/preceding-sibling::tocentry[1]">
              <xsl:call-template name="href"><xsl:with-param name="entry" select="$entry/preceding-sibling::tocentry[1]"/></xsl:call-template>
            </xsl:if>
          </xsl:attribute>
        </xsl:if>

        <header class="topbar">
          <a class="site" href="/"><xsl:value-of select="$title"/></a>
          <span class="queue"><xsl:value-of select="$page/head/title"/></span>
          <span class="progress" id="progress"></span>
          <button type="button" class="help-toggle" data-action="help" title="Keyboard shortcuts (?)">?</button>
        </header>

        <ul id="targets" hidden="hidden">
          <xsl:for-each select="$layout/config[@param='target']">
            <li data-key="{@altval}" data-path="{@value}"><xsl:value-of select="@value"/></li>
          </xsl:for-each>
        </ul>

        <xsl:choose>
          <xsl:when test="$kind = 'overview'"><xsl:call-template name="overview"><xsl:with-param name="page" select="$page"/></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:call-template name="queue"><xsl:with-param name="page" select="$page"/></xsl:call-template></xsl:otherwise>
        </xsl:choose>

        <aside class="help" id="help" hidden="hidden">
          <h2>Keyboard</h2>
          <dl>
            <dt><kbd>k</kbd> / <kbd>Enter</kbd></dt><dd>keep (file to the suggested folder)</dd>
            <xsl:for-each select="$layout/config[@param='target']">
              <dt><kbd><xsl:value-of select="@altval"/></kbd></dt><dd>keep in <code><xsl:value-of select="@value"/></code></dd>
            </xsl:for-each>
            <dt><kbd>d</kbd></dt><dd>delete</dd>
            <dt><kbd>s</kbd></dt><dd>skip (decide later)</dd>
            <dt><kbd>←</kbd> <kbd>→</kbd></dt><dd>previous / next file</dd>
            <dt><kbd>u</kbd></dt><dd>next undecided file</dd>
            <dt><kbd>o</kbd></dt><dd>open the original in a new tab</dd>
            <dt><kbd>?</kbd></dt><dd>show / hide this help</dd>
          </dl>
        </aside>
        <script src="/review.js"></script>
      </body>
    </html>
  </xsl:template>

  <!-- ── overview: index.xml + the list of queues ──────────────────────── -->

  <xsl:template name="overview">
    <xsl:param name="page"/>
    <main class="overview-main">
      <h1><xsl:value-of select="$page/head/title"/></h1>
      <p class="summary"><xsl:value-of select="$page/head/summary"/></p>
      <xsl:apply-templates select="$page/db:para"/>
      <ol class="queues">
        <xsl:for-each select="$queues">
          <xsl:variable name="q" select="document(@page)/webpage"/>
          <li data-queue="{$q/@id}" data-count="{count($q/db:section[@role='review-item'])}">
            <a>
              <xsl:attribute name="href"><xsl:call-template name="href"><xsl:with-param name="entry" select="."/></xsl:call-template></xsl:attribute>
              <span class="q-title"><xsl:value-of select="$q/head/title"/></span>
              <span class="q-summary"><xsl:value-of select="$q/head/summary"/></span>
              <span class="q-bar"><span class="q-fill"></span></span>
              <span class="q-count"></span>
            </a>
          </li>
        </xsl:for-each>
      </ol>
      <p class="start"><a class="button" id="resume" href="#">Resume reviewing →</a></p>
    </main>
  </xsl:template>

  <!-- ── queue: one file in focus at a time ────────────────────────────── -->

  <xsl:template name="queue">
    <xsl:param name="page"/>
    <main class="stage">
      <xsl:apply-templates select="$page/db:section[@role='review-item']"/>
      <section class="done" id="done" hidden="hidden">
        <h1>This queue is done.</h1>
        <p id="done-next"></p>
      </section>
    </main>
    <footer class="actions">
      <button type="button" data-action="prev" title="Previous (←)">←</button>
      <button type="button" class="keep" data-action="keep" title="Keep (k)">Keep <small id="keep-target"></small></button>
      <span class="targets" id="target-buttons"></span>
      <button type="button" class="delete" data-action="delete" title="Delete (d)">Delete</button>
      <button type="button" class="skip" data-action="skip" title="Skip (s)">Skip</button>
      <button type="button" data-action="next" title="Next (→)">→</button>
    </footer>
  </xsl:template>

  <xsl:template match="db:section[@role='review-item']">
    <xsl:variable name="s" select="sidebar[@role='item-metadata']/db:para[@role='suggestion']"/>
    <article class="item" id="{@xml:id}" data-uuid="{@xml:id}" data-kind="{@condition}"
             data-suggest="{$s/db:phrase[@role='decision']}" data-target="{$s/db:filename[@role='target']}"
             data-taken="{sidebar//db:varlistentry[@role='taken']//db:date}"
             hidden="hidden">
      <header class="item-head">
        <h1 class="filename"><xsl:value-of select="db:title"/></h1>
        <p class="path"><xsl:value-of select="sidebar//db:varlistentry[@role='path']//db:filename"/></p>
        <p class="status" aria-live="polite"></p>
      </header>
      <div class="viewer">
        <xsl:apply-templates select="db:mediaobject | db:programlisting | db:para"/>
      </div>
      <xsl:apply-templates select="sidebar"/>
    </article>
  </xsl:template>

  <!-- content: images use the large preview; the original is one key (o) away -->
  <xsl:template match="db:mediaobject[@role='image']">
    <figure class="content image">
      <img alt="" data-src="{db:imageobject[not(@role)]/db:imagedata/@fileref}"
           data-fallback="{db:imageobject[@role='original']/db:imagedata/@fileref}"/>
    </figure>
  </xsl:template>

  <xsl:template match="db:mediaobject[@role='video']">
    <figure class="content video">
      <video controls="controls" preload="none" data-src="{db:videoobject/db:videodata/@fileref}"
             data-poster="{db:imageobject[@role='poster']/db:imagedata/@fileref}"></video>
    </figure>
  </xsl:template>

  <xsl:template match="db:mediaobject[@role='audio']">
    <figure class="content audio">
      <audio controls="controls" preload="none" data-src="{db:audioobject/db:audiodata/@fileref}"></audio>
    </figure>
  </xsl:template>

  <xsl:template match="db:mediaobject[@role='document']">
    <figure class="content document">
      <iframe title="document preview" data-src="{db:textobject/db:phrase/@xlink:href}"></iframe>
    </figure>
  </xsl:template>

  <xsl:template match="db:programlisting[@role='text']">
    <pre class="content text" data-text="{@xlink:href}">loading…</pre>
  </xsl:template>

  <xsl:template match="db:para[@role='no-preview']">
    <div class="content none">
      <p><xsl:apply-templates/></p>
    </div>
  </xsl:template>

  <!-- sidebar: the item's metadata -->
  <xsl:template match="sidebar[@role='item-metadata']">
    <aside class="sidebar">
      <h2><xsl:value-of select="db:title"/></h2>
      <dl>
        <xsl:for-each select="db:variablelist/db:varlistentry">
          <dt><xsl:value-of select="db:term"/></dt>
          <dd class="{@role}"><xsl:apply-templates select="db:listitem/db:para/node()"/></dd>
        </xsl:for-each>
      </dl>
      <xsl:if test="db:itemizedlist[@role='duplicates']/db:listitem">
        <h3>Identical copies</h3>
        <ul class="duplicates">
          <xsl:for-each select="db:itemizedlist[@role='duplicates']/db:listitem">
            <li><xsl:apply-templates select="db:para/node()"/></li>
          </xsl:for-each>
        </ul>
      </xsl:if>
      <xsl:for-each select="db:para[@role='suggestion']">
        <p class="suggestion {db:phrase[@role='decision']}">
          Suggested: <strong><xsl:value-of select="db:phrase[@role='decision']"/></strong>
          <xsl:if test="string(db:filename[@role='target'])"> → <code><xsl:value-of select="db:filename[@role='target']"/></code></xsl:if>
          <xsl:if test="db:phrase[@role='reason']"><br/><small><xsl:value-of select="db:phrase[@role='reason']"/></small></xsl:if>
        </p>
      </xsl:for-each>
    </aside>
  </xsl:template>

  <!-- inline DocBook -->
  <xsl:template match="db:para"><p><xsl:apply-templates/></p></xsl:template>
  <xsl:template match="db:filename"><code class="fname"><xsl:apply-templates/></code></xsl:template>
  <xsl:template match="db:date"><time><xsl:apply-templates/></time></xsl:template>
  <xsl:template match="db:code | db:literal"><code><xsl:apply-templates/></code></xsl:template>
  <xsl:template match="db:emphasis"><em><xsl:apply-templates/></em></xsl:template>
  <xsl:template match="db:link">
    <a href="{@xlink:href}" target="_blank" rel="noopener"><xsl:apply-templates/></a>
  </xsl:template>
</xsl:stylesheet>
