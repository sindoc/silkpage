<?xml version="1.0"?>
<!-- =======================================================================
     modern26: SilkPage's 2026 theme. CSS: core/src/css/modern26/main.css

       main.xsl    the page and its content
       head.xsl    <head>
       header.xsl  banner and main menu
       toc.xsl     breadcrumb and section menu
       footer.xsl  footer
       param.xsl   ids and settings
       chunk.xsl   writes one file per page

     Began as a copy of the ala theme. Every section of the main menu has a
     colour: hue-1, hue-2, ... in menu order, hue-0 for pages outside the menu.
     ======================================================================= -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:db="http://docbook.org/ns/docbook"
                exclude-result-prefixes="db"
                version="1.0">

  <xsl:import href="http://silkpage.markupware.com/release/core/current/src/xsl/common/main.xsl"/>
  <xsl:import href="../common/utils.xsl"/>
  <xsl:import href="../common/toc.xsl"/>
  <xsl:include href="param.xsl"/>
  <xsl:include href="head.xsl"/>
  <xsl:include href="header.xsl"/>
  <xsl:include href="toc.xsl"/>
  <xsl:include href="footer.xsl"/>

  <xsl:output indent="yes" method="xml" encoding="UTF-8"/>

  <xsl:param name="autolayout" select="document($autolayout-file, /*)"/>
  <xsl:param name="local.l10n.xml" select="document('../common/l10n.xml')"/>

<!-- ============================== the page ============================== -->

  <xsl:template match="webpage">
    <xsl:variable name="id" select="@id"/>
    <xsl:variable name="entry" select="$autolayout/autolayout//*[@id = $id][1]"/>
    <xsl:variable name="is-home" select="$id = $autolayout/autolayout/toc[1]/@id"/>
    <xsl:variable name="relpath">
      <xsl:call-template name="root-rel-path">
        <xsl:with-param name="webpage" select="."/>
      </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="hue">
      <xsl:call-template name="hue">
        <xsl:with-param name="entry" select="$entry"/>
      </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="secnav">
      <xsl:call-template name="section-menu">
        <xsl:with-param name="entry" select="$entry"/>
        <xsl:with-param name="relpath" select="$relpath"/>
      </xsl:call-template>
    </xsl:variable>
    <xsl:variable name="sidebars" select="sidebar | $autolayout/autolayout/sidebar"/>
    <xsl:variable name="has-sidebar" select="$sidebars or string($secnav) != ''"/>

    <html>
      <xsl:attribute name="lang">
        <xsl:choose>
          <xsl:when test="@lang"><xsl:value-of select="@lang"/></xsl:when>
          <xsl:when test="$site.lang != ''"><xsl:value-of select="$site.lang"/></xsl:when>
          <xsl:otherwise>en</xsl:otherwise>
        </xsl:choose>
      </xsl:attribute>
      <xsl:apply-templates select="head" mode="head.mode"/>
      <body class="{$id} {$hue}">
        <a class="skip" href="#{$content.label}">Skip to content</a>
        <xsl:call-template name="header">
          <xsl:with-param name="entry" select="$entry"/>
          <xsl:with-param name="relpath" select="$relpath"/>
        </xsl:call-template>
        <xsl:if test="$is-home">
          <div id="hero">
            <h1><xsl:value-of select="head/title"/></h1>
            <p><xsl:value-of select="head/summary"/></p>
          </div>
        </xsl:if>
        <div id="{$body.label}">
          <xsl:if test="$has-sidebar">
            <xsl:attribute name="class">with-sidebar</xsl:attribute>
          </xsl:if>
          <main id="{$content.label}">
            <xsl:if test="not($is-home)">
              <xsl:call-template name="breadcrumb">
                <xsl:with-param name="entry" select="$entry"/>
                <xsl:with-param name="relpath" select="$relpath"/>
              </xsl:call-template>
              <h1><xsl:value-of select="head/title"/></h1>
            </xsl:if>
            <xsl:apply-templates select="*[not(self::head or self::sidebar or self::config)]
                                         | processing-instruction('php')"/>
            <xsl:if test="$id = $sitemap.label">
              <xsl:apply-templates select="$autolayout/autolayout" mode="sitemap">
                <xsl:with-param name="pageid" select="$id"/>
              </xsl:apply-templates>
            </xsl:if>
            <xsl:if test="$id = $feeds.label">
              <xsl:call-template name="feeds"/>
            </xsl:if>
            <xsl:apply-templates select="config" mode="external"/>
            <xsl:call-template name="process.footnotes"/>
          </main>
          <xsl:if test="$has-sidebar">
            <aside id="{$sidebar.label}">
              <xsl:copy-of select="$secnav"/>
              <xsl:for-each select="$sidebars">
                <div>
                  <xsl:copy-of select="@id"/>
                  <xsl:attribute name="class">
                    <xsl:value-of select="normalize-space(concat(@role, ' sidebar'))"/>
                  </xsl:attribute>
                  <!-- the site's config.xsl may have its own template for sidebar -->
                  <xsl:apply-templates select=".">
                    <xsl:with-param name="page" select="$id"/>
                  </xsl:apply-templates>
                </div>
              </xsl:for-each>
              <xsl:call-template name="user.sidebar.template"/>
            </aside>
          </xsl:if>
        </div>
        <xsl:call-template name="webpage.footer">
          <xsl:with-param name="relpath" select="$relpath"/>
        </xsl:call-template>
        <xsl:call-template name="user.footer.template"/>
      </body>
    </html>
  </xsl:template>

  <!-- the enclosing div with the id is written above -->
  <xsl:template match="webpage/sidebar | autolayout/sidebar">
    <xsl:apply-templates/>
  </xsl:template>

<!-- ============================== helpers =============================== -->

  <!-- The colour of a page: that of the entry of the main menu it is under. -->
  <xsl:template name="hue">
    <xsl:param name="entry" select="."/>
    <xsl:variable name="top" select="$entry/ancestor-or-self::tocentry[parent::toc]"/>
    <xsl:text>hue-</xsl:text>
    <xsl:choose>
      <xsl:when test="$top">
        <xsl:value-of select="count($top/preceding-sibling::tocentry) mod $hues + 1"/>
      </xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A link to an entry of autolayout.xml. -->
  <xsl:template name="entry-link">
    <xsl:param name="entry" select="."/>
    <xsl:param name="relpath"/>
    <xsl:param name="current" select="false()"/>
    <xsl:param name="text" select="$entry/title"/>
    <a>
      <xsl:attribute name="href">
        <xsl:choose>
          <xsl:when test="$entry/@href"><xsl:value-of select="$entry/@href"/></xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="$relpath"/>
            <xsl:choose>
              <xsl:when test="starts-with($entry/@dir, '/')">
                <xsl:value-of select="substring($entry/@dir, 2)"/>
              </xsl:when>
              <xsl:otherwise><xsl:value-of select="$entry/@dir"/></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="concat($filename-prefix, $entry/@filename)"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:attribute>
      <xsl:if test="$current">
        <xsl:attribute name="aria-current">page</xsl:attribute>
      </xsl:if>
      <xsl:value-of select="normalize-space($text)"/>
    </a>
  </xsl:template>

<!-- ============================== content =============================== -->

  <xsl:template match="section">
    <section>
      <xsl:copy-of select="@id"/>
      <xsl:if test="@role">
        <xsl:attribute name="class"><xsl:value-of select="@role"/></xsl:attribute>
      </xsl:if>
      <xsl:apply-templates/>
      <xsl:call-template name="process.chunk.footnotes"/>
    </section>
  </xsl:template>

  <!-- h2 in a section of the page, h3 in a section of that, and so on -->
  <xsl:template match="section/title | section/db:title">
    <xsl:call-template name="heading">
      <xsl:with-param name="level" select="count(ancestor::section) + 1"/>
      <xsl:with-param name="content"><xsl:apply-templates/></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- called by the DocBook stylesheets for db:section -->
  <xsl:template name="section.heading">
    <xsl:param name="section" select="."/>
    <xsl:param name="level" select="1"/>
    <xsl:param name="allow-anchors" select="1"/>
    <xsl:param name="title"/>
    <xsl:param name="class"/>
    <xsl:call-template name="heading">
      <xsl:with-param name="level" select="count(ancestor::section) + $level + 1"/>
      <xsl:with-param name="content" select="$title"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="heading">
    <xsl:param name="level"/>
    <xsl:param name="content"/>
    <xsl:variable name="h">
      <xsl:choose>
        <xsl:when test="$level &gt; 6">6</xsl:when>
        <xsl:otherwise><xsl:value-of select="$level"/></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:element name="h{$h}"><xsl:copy-of select="$content"/></xsl:element>
  </xsl:template>

</xsl:stylesheet>
