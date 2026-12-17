<?xml version="1.0"?>
<!-- modern26: <head>. Feeds, styles and scripts come from common/head.xsl. -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="1.0">

  <xsl:template match="head" mode="head.mode">
    <xsl:variable name="page" select="ancestor::webpage"/>
    <head>
      <meta name="viewport" content="width=device-width, initial-scale=1"/>
      <xsl:apply-templates select="title | summary | keywords" mode="head.mode"/>
      <xsl:if test="$site.author != ''">
        <meta name="author" content="{$site.author}"/>
      </xsl:if>
      <meta name="generator" content="SilkPage"/>
      <xsl:apply-templates select="$autolayout/autolayout/style
                                   | $autolayout/autolayout/script
                                   | $autolayout/autolayout/meta
                                   | $autolayout/autolayout/headlink" mode="head.mode">
        <xsl:with-param name="webpage" select="$page"/>
      </xsl:apply-templates>
      <!-- other elements are data about the page, not content for the browser -->
      <xsl:apply-templates select="style | script | meta" mode="head.mode"/>
      <xsl:apply-templates select="$page/config" mode="head.mode"/>
      <xsl:call-template name="user.head.content">
        <xsl:with-param name="node" select="$page"/>
      </xsl:call-template>
    </head>
  </xsl:template>

  <!-- "Roadmap – SilkPage"; on the home page only its own title -->
  <xsl:template match="head/title" mode="head.mode">
    <xsl:variable name="site" select="$autolayout/autolayout/config[@param = 'title'][1]/@value"/>
    <title>
      <xsl:value-of select="."/>
      <xsl:if test="$site and not(contains(., $site))">
        <xsl:value-of select="concat(' &#8211; ', $site)"/>
      </xsl:if>
    </title>
  </xsl:template>

</xsl:stylesheet>
