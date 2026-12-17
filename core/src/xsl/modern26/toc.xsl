<?xml version="1.0"?>
<!-- modern26: where the page is in the site: breadcrumb and section menu. -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="1.0">

  <!-- only below the first level; above that the main menu says it all -->
  <xsl:template name="breadcrumb">
    <xsl:param name="entry"/>
    <xsl:param name="relpath"/>
    <xsl:if test="$entry/parent::tocentry">
      <nav id="{$breadcrumb.label}" aria-label="Breadcrumb">
        <ol>
          <xsl:for-each select="$entry/ancestor::tocentry">
            <li>
              <xsl:call-template name="entry-link">
                <xsl:with-param name="relpath" select="$relpath"/>
              </xsl:call-template>
            </li>
          </xsl:for-each>
          <li aria-current="page"><xsl:value-of select="$entry/title"/></li>
        </ol>
      </nav>
    </xsl:if>
  </xsl:template>

  <!-- the pages of the section this page is in -->
  <xsl:template name="section-menu">
    <xsl:param name="entry"/>
    <xsl:param name="relpath"/>
    <xsl:variable name="top" select="$entry/ancestor-or-self::tocentry[parent::toc]"/>
    <xsl:if test="$top/tocentry[not(@tocskip = '1')]">
      <nav id="{$secnav.label}" aria-label="{$top/title}">
        <ul>
          <xsl:apply-templates select="$top/tocentry[not(@tocskip = '1')]" mode="section-menu">
            <xsl:with-param name="entry" select="$entry"/>
            <xsl:with-param name="relpath" select="$relpath"/>
          </xsl:apply-templates>
        </ul>
      </nav>
    </xsl:if>
  </xsl:template>

  <xsl:template match="tocentry" mode="section-menu">
    <xsl:param name="entry"/>
    <xsl:param name="relpath"/>
    <li>
      <xsl:call-template name="entry-link">
        <xsl:with-param name="relpath" select="$relpath"/>
        <xsl:with-param name="current" select="@id = $entry/@id"/>
      </xsl:call-template>
      <!-- deeper pages only along the way to this one -->
      <xsl:if test="tocentry[not(@tocskip = '1')] and descendant-or-self::*[@id = $entry/@id]">
        <ul>
          <xsl:apply-templates select="tocentry[not(@tocskip = '1')]" mode="section-menu">
            <xsl:with-param name="entry" select="$entry"/>
            <xsl:with-param name="relpath" select="$relpath"/>
          </xsl:apply-templates>
        </ul>
      </xsl:if>
    </li>
  </xsl:template>

  <!-- the site map: each section in its own colour -->
  <xsl:template name="sitemap.tocentry">
    <xsl:param name="pageid"/>
    <xsl:param name="relpath"/>
    <xsl:variable name="hue"><xsl:call-template name="hue"/></xsl:variable>
    <li class="{$hue}">
      <p>
        <xsl:call-template name="entry-link">
          <xsl:with-param name="relpath" select="$relpath"/>
          <xsl:with-param name="current" select="@id = $pageid"/>
        </xsl:call-template>
        <xsl:text> </xsl:text>
        <span class="summary"><xsl:value-of select="summary"/></span>
      </p>
      <xsl:if test="tocentry">
        <ul>
          <xsl:apply-templates select="tocentry" mode="sitemap">
            <xsl:with-param name="pageid" select="$pageid"/>
            <xsl:with-param name="relpath" select="$relpath"/>
          </xsl:apply-templates>
        </ul>
      </xsl:if>
    </li>
  </xsl:template>

</xsl:stylesheet>
