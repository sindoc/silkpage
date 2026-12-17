<?xml version="1.0"?>
<!-- modern26: the banner with the site's name, its links, and the main menu. -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="1.0">

  <xsl:template name="header">
    <xsl:param name="entry"/>
    <xsl:param name="relpath"/>
    <xsl:variable name="layout" select="$autolayout/autolayout"/>
    <xsl:variable name="banner" select="$layout/config[@param = 'banner'][1]"/>
    <header id="{$header.label}">
      <div class="bar">
        <a id="{$title.label}" href="{$relpath}{$layout/toc[1]/@filename}">
          <xsl:choose>
            <xsl:when test="$banner">
              <img src="{$relpath}{$banner/@value}" alt="{$banner/@altval}"/>
            </xsl:when>
            <xsl:when test="$layout/config[@param = 'title']">
              <xsl:value-of select="$layout/config[@param = 'title'][1]/@value"/>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="$layout/toc[1]/title"/></xsl:otherwise>
          </xsl:choose>
        </a>
        <xsl:call-template name="config-links">
          <xsl:with-param name="label" select="$headitems.label"/>
          <xsl:with-param name="items" select="config[@param = 'headlink'] | $layout/config[@param = 'headlink']"/>
          <xsl:with-param name="relpath" select="$relpath"/>
        </xsl:call-template>
      </div>
      <xsl:variable name="sections" select="$layout/toc[1]/tocentry[not(@tocskip = '1')]"/>
      <xsl:if test="$sections">
        <nav id="{$primnav.label}" aria-label="Main">
          <ul>
            <xsl:for-each select="$sections">
              <xsl:variable name="hue"><xsl:call-template name="hue"/></xsl:variable>
              <li>
                <xsl:attribute name="class">
                  <xsl:value-of select="$hue"/>
                  <xsl:if test="descendant-or-self::*[@id = $entry/@id]"> here</xsl:if>
                </xsl:attribute>
                <xsl:call-template name="entry-link">
                  <xsl:with-param name="relpath" select="$relpath"/>
                  <xsl:with-param name="current" select="@id = $entry/@id"/>
                </xsl:call-template>
              </li>
            </xsl:for-each>
          </ul>
        </nav>
      </xsl:if>
    </header>
  </xsl:template>

  <!-- <config param="headlink|footlink" value="PAGE-ID or URL" altval="Text"/>.
       A page the site does not have is left out. -->
  <xsl:template name="config-links">
    <xsl:param name="label"/>
    <xsl:param name="items"/>
    <xsl:param name="relpath"/>
    <xsl:variable name="known" select="$items[contains(@value, '://')
                                       or @value = $autolayout/autolayout//*[@page or @href]/@id]"/>
    <xsl:if test="$known">
      <ul id="{$label}">
        <xsl:for-each select="$known">
          <xsl:variable name="value" select="@value"/>
          <li>
            <xsl:choose>
              <xsl:when test="contains($value, '://')">
                <a href="{$value}"><xsl:value-of select="@altval"/></a>
              </xsl:when>
              <xsl:otherwise>
                <xsl:call-template name="entry-link">
                  <xsl:with-param name="entry" select="$autolayout/autolayout//*[@id = $value][1]"/>
                  <xsl:with-param name="relpath" select="$relpath"/>
                  <xsl:with-param name="text" select="@altval"/>
                </xsl:call-template>
              </xsl:otherwise>
            </xsl:choose>
          </li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

</xsl:stylesheet>
