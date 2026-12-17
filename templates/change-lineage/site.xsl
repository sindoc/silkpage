<?xml version="1.0" encoding="UTF-8"?>
<!-- change-lineage/site.xsl: layout.xml + <webpage>s (see collect.py) to static HTML.
     Run: ./build.sh -->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common" xmlns:db="http://docbook.org/ns/docbook"
    xmlns:xlink="http://www.w3.org/1999/xlink" extension-element-prefixes="exsl"
    exclude-result-prefixes="db xlink exsl">
  <xsl:output method="html" encoding="UTF-8" indent="no" doctype-system="about:legacy-compat"/>
  <xsl:param name="out" select="'.'"/>
  <xsl:variable name="site" select="/layout/config[@param='title']/@value"/>
  <xsl:variable name="entries" select="/layout/toc/tocentry"/>

  <xsl:template match="/layout">
    <xsl:variable name="index" select="document(toc/@page)/webpage"/>
    <exsl:document href="{$out}/index.html" method="html" encoding="UTF-8" indent="no" doctype-system="about:legacy-compat">
      <html lang="en">
        <xsl:call-template name="head"><xsl:with-param name="title" select="$site"/></xsl:call-template>
        <body><main>
          <h1><xsl:value-of select="$index/head/title"/></h1>
          <p class="lead"><xsl:value-of select="$index/head/summary"/></p>
          <xsl:call-template name="group"><xsl:with-param name="v" select="'ready'"/><xsl:with-param name="t" select="'Ready now'"/></xsl:call-template>
          <xsl:call-template name="group"><xsl:with-param name="v" select="'commit'"/><xsl:with-param name="t" select="'Needs a commit first'"/></xsl:call-template>
          <xsl:call-template name="group"><xsl:with-param name="v" select="'decide'"/><xsl:with-param name="t" select="'Needs a decision'"/></xsl:call-template>
          <h2>Checked and ruled out</h2>
          <dl class="excluded">
            <xsl:for-each select="$index/db:variablelist/db:varlistentry">
              <dt><xsl:value-of select="db:term"/></dt><dd><xsl:value-of select="db:listitem/db:para"/></dd>
            </xsl:for-each>
          </dl>
        </main></body>
      </html>
    </exsl:document>
    <xsl:for-each select="$entries">
      <exsl:document href="{$out}/{@dir}/{@filename}" method="html" encoding="UTF-8" indent="no" doctype-system="about:legacy-compat">
        <xsl:apply-templates select="document(@page)/webpage"/>
      </exsl:document>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="head">
    <xsl:param name="title"/><xsl:param name="up"/>
    <head>
      <meta charset="utf-8"/><meta name="viewport" content="width=device-width, initial-scale=1"/>
      <title><xsl:value-of select="$title"/></title>
      <link rel="stylesheet" href="{$up}tokens.css"/><link rel="stylesheet" href="{$up}lineage.css"/>
    </head>
  </xsl:template>

  <xsl:template name="group">
    <xsl:param name="v"/><xsl:param name="t"/>
    <h2><xsl:value-of select="$t"/></h2>
    <ul class="list {$v}">
      <xsl:for-each select="$entries">
        <xsl:variable name="e" select="."/>
        <xsl:for-each select="document(@page)/webpage[@role=$v]">
          <li>
            <div><a class="name" href="{$e/@dir}/{$e/@filename}"><xsl:value-of select="head/title"/></a>
              <p><xsl:value-of select="head/summary"/></p></div>
            <p class="size"><xsl:value-of select="sidebar//db:varlistentry[db:term='Repository']/db:listitem"/><br/>
              <xsl:value-of select="sidebar//db:varlistentry[db:term='Files']/db:listitem"/> files, <xsl:value-of select="sidebar//db:varlistentry[db:term='Lines']/db:listitem"/></p>
          </li>
        </xsl:for-each>
      </xsl:for-each>
    </ul>
  </xsl:template>

  <xsl:template match="webpage">
    <html lang="en">
      <xsl:call-template name="head"><xsl:with-param name="title" select="concat(head/title, ' - ', $site)"/><xsl:with-param name="up" select="'../'"/></xsl:call-template>
      <body><main>
        <nav><a href="../index.html">All changes</a></nav>
        <h1><xsl:value-of select="head/title"/></h1>
        <p class="lead"><xsl:value-of select="head/summary"/></p>
        <p class="next"><strong>Next step: </strong><xsl:value-of select="db:para[@role='next']"/></p>
        <dl class="meta">
          <xsl:for-each select="sidebar/db:variablelist/db:varlistentry">
            <div><dt><xsl:value-of select="db:term"/></dt><dd><xsl:value-of select="db:listitem/db:para"/></dd></div>
          </xsl:for-each>
        </dl>

        <h2>Lineage</h2>
        <p>Select a step to see what it rests on and what depends on it.</p>
        <div class="lineage" id="lineage">
          <xsl:call-template name="strand"><xsl:with-param name="r" select="'data'"/><xsl:with-param name="t" select="'Data'"/><xsl:with-param name="d" select="'What Git holds'"/></xsl:call-template>
          <xsl:call-template name="strand"><xsl:with-param name="r" select="'information'"/><xsl:with-param name="t" select="'Information'"/><xsl:with-param name="d" select="'What it means, and what was checked'"/></xsl:call-template>
          <xsl:call-template name="strand"><xsl:with-param name="r" select="'insight'"/><xsl:with-param name="t" select="'Insight'"/><xsl:with-param name="d" select="'What follows from it'"/></xsl:call-template>
        </div>

        <h2>Checks</h2>
        <xsl:for-each select="db:section[@role='evidence']/db:section">
          <details id="{@xml:id}"><summary><xsl:value-of select="title"/></summary>
            <p>Source: <xsl:value-of select="db:para[@role='how']"/></p>
            <pre><xsl:value-of select="db:para[@role='result']"/></pre></details>
        </xsl:for-each>

        <xsl:if test="db:section[@role='commits']/db:section">
          <h2>Commits</h2>
          <ul class="commits">
            <xsl:for-each select="db:section[@role='commits']/db:section">
              <li><xsl:choose>
                  <xsl:when test="db:link/@xlink:href"><a href="{db:link/@xlink:href}"><code><xsl:value-of select="db:link"/></code></a></xsl:when>
                  <xsl:otherwise><code><xsl:value-of select="db:link"/></code></xsl:otherwise>
                </xsl:choose><xsl:text> </xsl:text><xsl:value-of select="title"/>
                <span class="by"><xsl:value-of select="db:author"/>, <xsl:value-of select="db:date"/></span></li>
            </xsl:for-each>
          </ul>
        </xsl:if>

        <h2 id="changes">Files</h2>
        <xsl:for-each select="db:section[@role='files']/db:section">
          <details class="file"><summary><code><xsl:value-of select="title"/></code>
              <span class="count">+<xsl:value-of select="@added"/> −<xsl:value-of select="@removed"/></span></summary>
            <pre class="diff"><xsl:for-each select="db:programlisting/db:line"><span class="{@role}"><xsl:value-of select="."/><xsl:text>&#10;</xsl:text></span></xsl:for-each></pre>
            <xsl:if test="db:para"><p><xsl:value-of select="db:para"/></p></xsl:if></details>
        </xsl:for-each>
      </main><script src="../lineage.js"></script></body>
    </html>
  </xsl:template>

  <xsl:template name="strand">
    <xsl:param name="r"/><xsl:param name="t"/><xsl:param name="d"/>
    <section>
      <h3><xsl:value-of select="$t"/></h3><p class="what"><xsl:value-of select="$d"/></p>
      <xsl:for-each select="db:section[@role='lineage']/db:itemizedlist[@role=$r]/db:listitem">
        <button type="button" aria-pressed="false" data-step="{@xml:id}" data-rests="{@linkend}"><xsl:value-of select="db:para"/></button>
      </xsl:for-each>
      <xsl:if test="$r='information'">
        <xsl:for-each select="db:section[@role='evidence']/db:section">
          <button type="button" class="check" aria-pressed="false" data-step="{@xml:id}" data-rests="">Check: <xsl:value-of select="title"/></button>
        </xsl:for-each>
      </xsl:if>
    </section>
  </xsl:template>
</xsl:stylesheet>
