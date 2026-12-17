<?xml version="1.0"?>
<!-- modern26: the footer. -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="1.0">

  <xsl:template name="webpage.footer">
    <xsl:param name="relpath"/>
    <xsl:variable name="id" select="@id"/>
    <xsl:variable name="layout" select="$autolayout/autolayout"/>
    <xsl:variable name="copyright" select="(head/copyright | $layout/copyright[not(current()/head/copyright)])[1]"/>
    <xsl:variable name="licence" select="$layout//*[@id = $copyright/@role][1]"/>
    <!-- $Date: 2008/10/28 23:51:45 $ -->
    <xsl:variable name="date" select="translate(substring(config[@param = 'rcsdate'][1]/@value, 8, 10), '/', '-')"/>
    <footer id="{$footer.label}">
      <xsl:if test="$copyright">
        <p class="{$copyright.label}">
          <xsl:text>&#169; </xsl:text>
          <xsl:for-each select="$copyright/year">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:value-of select="."/>
          </xsl:for-each>
          <xsl:text> </xsl:text>
          <xsl:for-each select="$copyright/holder">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:choose>
              <xsl:when test="@role"><a href="{@role}"><xsl:value-of select="."/></a></xsl:when>
              <xsl:otherwise><xsl:value-of select="."/></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
        </p>
      </xsl:if>
      <ul>
        <xsl:if test="$licence">
          <li>
            <xsl:call-template name="entry-link">
              <xsl:with-param name="entry" select="$licence"/>
              <xsl:with-param name="relpath" select="$relpath"/>
            </xsl:call-template>
          </li>
        </xsl:if>
        <xsl:if test="$layout//*[@id = $id]/@page">
          <li><a href="{$relpath}{$layout//*[@id = $id][1]/@page}">XML source</a></li>
        </xsl:if>
        <xsl:if test="$generate.rdf = 'yes'">
          <li><a href="{$layout//*[@id = $id][1]/@filename}{$rdf.ext}">RDF</a></li>
        </xsl:if>
        <li><a href="{$site.generator.url}">Made with SilkPage</a></li>
      </ul>
      <xsl:if test="number(substring($date, 1, 4)) &gt; 0">
        <p class="{$updated.label}">
          <xsl:text>Updated </xsl:text>
          <time datetime="{$date}"><xsl:value-of select="$date"/></time>
        </p>
      </xsl:if>
      <xsl:call-template name="config-links">
        <xsl:with-param name="label" select="$footitems.label"/>
        <xsl:with-param name="items" select="$layout/config[@param = 'footlink']"/>
        <xsl:with-param name="relpath" select="$relpath"/>
      </xsl:call-template>
    </footer>
  </xsl:template>

</xsl:stylesheet>
