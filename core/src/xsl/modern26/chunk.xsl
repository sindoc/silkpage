<?xml version="1.0"?>
<!-- modern26: one file per page. Start here; see main.xsl for the theme. -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="1.0">

  <xsl:import href="main.xsl"/>
  <xsl:import href="http://docbook.sourceforge.net/release/xsl/current/html/chunker.xsl"/>
  <xsl:include href="http://silkpage.markupware.com/release/core/current/src/xsl/common/chunk.xsl"/>

  <xsl:output indent="yes" method="xml" encoding="UTF-8"/>

  <!-- the HTML5 doctype, as XSLT 1.0 can write it; without one, browsers use quirks mode -->
  <xsl:param name="chunker.output.doctype-system" select="'about:legacy-compat'"/>

</xsl:stylesheet>
