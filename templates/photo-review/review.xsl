<?xml version="1.0" encoding="UTF-8"?>
<!--
  photo-review/review.xsl - render a photo review <webpage> as HTML.

  Input:  the XML written by `singine photo page` (a silkpage webpage):
            webpage/head/title, webpage/head/summary
            section[@role='photo-group']            one group of similar shots
              mediaobject[@condition=UUID]          one photo or video
                @role = "pick photo" | "alt video" ...  (pick = suggested keeper)
                imageobject/imagedata/@fileref      thumbnail URL
                caption/para                        filename, size, flags

  Output: an HTML page that loads review.css and review.js from the same
          directory.  All behaviour (keys, saving decisions) is in review.js;
          this stylesheet only lays things out.

  Run:    xsltproc review.xsl 2019.xml > 2019.html   (or: silkpage review)
-->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html" encoding="UTF-8" indent="yes"
              doctype-system="about:legacy-compat"/>

  <xsl:template match="/webpage">
    <html lang="en">
      <head>
        <meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <title><xsl:value-of select="head/title"/></title>
        <link rel="stylesheet" href="review.css"/>
      </head>
      <body>
        <header class="bar">
          <h1><xsl:value-of select="head/title"/></h1>
          <p class="summary"><xsl:value-of select="head/summary"/></p>
          <p class="progress" id="progress"></p>
          <p class="keys">
            <kbd>space</kbd> accept suggestion ·
            <kbd>a</kbd> keep all · <kbd>x</kbd> delete all ·
            <kbd>←</kbd><kbd>→</kbd> choose photo ·
            <kbd>k</kbd> keep · <kbd>d</kbd> delete ·
            <kbd>↓</kbd><kbd>↑</kbd> next / previous group ·
            <kbd>u</kbd> hide decided
          </p>
        </header>
        <main>
          <xsl:apply-templates select="section[@role='photo-group']"/>
        </main>
        <script src="review.js"></script>
      </body>
    </html>
  </xsl:template>

  <xsl:template match="section">
    <section class="group" id="{@xml:id}">
      <h2><xsl:value-of select="title"/></h2>
      <div class="items">
        <xsl:apply-templates select="mediaobject"/>
      </div>
    </section>
  </xsl:template>

  <xsl:template match="mediaobject">
    <figure class="item {@role}" data-uuid="{@condition}">
      <img loading="lazy" alt="" src="{imageobject/imagedata/@fileref}"/>
      <figcaption><xsl:value-of select="caption/para"/></figcaption>
    </figure>
  </xsl:template>
</xsl:stylesheet>
