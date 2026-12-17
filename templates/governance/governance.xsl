<?xml version="1.0" encoding="UTF-8"?>
<!-- governance.xsl: the Decision Hub's pages.
     `silkpage serve` gives it <hub>: navigation from layout.xml, one <webpage>,
     and the live data its <?hub …?> marks refer to.
     `silkpage render` gives it what singine answers: topics, mandate, result… -->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:db="http://docbook.org/ns/docbook" xmlns:xlink="http://www.w3.org/1999/xlink"
    exclude-result-prefixes="db xlink">
  <xsl:output method="html" encoding="UTF-8" indent="no" doctype-system="about:legacy-compat"/>
  <xsl:variable name="hub" select="/hub"/>

  <xsl:template match="/hub">
    <xsl:apply-templates select="webpage | *[not(self::nav) and not(../webpage)]"/>
  </xsl:template>

  <xsl:template name="page">
    <xsl:param name="title"/>
    <xsl:param name="body"/>
    <html lang="en">
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <title><xsl:value-of select="$title"/> - Decision Hub</title>
        <link rel="stylesheet" href="/tokens.css"/>
        <link rel="stylesheet" href="/governance.css"/>
        <script src="/governance.js" defer="defer"></script>
      </head>
      <body>
        <xsl:if test="$hub">
          <header><nav>
            <strong><xsl:value-of select="$hub/nav/@title"/></strong>
            <xsl:for-each select="$hub/nav/entry">
              <a href="{@href}"><xsl:if test="@current"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if><xsl:value-of select="."/><xsl:if test="@count &gt; 0"> (<xsl:value-of select="@count"/>)</xsl:if></a>
            </xsl:for-each>
          </nav></header>
        </xsl:if>
        <main>
          <h1><xsl:value-of select="$title"/></h1>
          <xsl:copy-of select="$body"/>
        </main>
      </body>
    </html>
  </xsl:template>

  <!-- ── pages from the site's XML ── -->
  <xsl:template match="webpage">
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="head/title"/>
      <xsl:with-param name="body">
        <p class="lead"><xsl:value-of select="head/summary"/></p>
        <xsl:apply-templates select="node()[not(self::head) and not(self::text())]"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="processing-instruction('hub')">
    <xsl:variable name="what" select="normalize-space(.)"/>
    <xsl:choose>
      <xsl:when test="$what = 'inbox'"><xsl:apply-templates select="$hub/inbox" mode="list"/></xsl:when>
      <xsl:when test="$what = 'documents'"><xsl:apply-templates select="$hub/documents" mode="list"/></xsl:when>
      <xsl:when test="$hub/down"><xsl:if test="$what = 'topics'"><p class="failed">Singine is not running. Start it with <code>singine up</code>, then reload this page.</p></xsl:if></xsl:when>
      <xsl:when test="$hub/error"><xsl:if test="$what = 'topics'"><p class="failed"><xsl:value-of select="$hub/error"/></p></xsl:if></xsl:when>
      <xsl:when test="$what = 'topics'"><xsl:apply-templates select="$hub/desk/topics" mode="list"/></xsl:when>
      <xsl:when test="$what = 'results'"><xsl:apply-templates select="$hub/desk/results" mode="list"/></xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="db:section"><section><xsl:apply-templates/></section></xsl:template>
  <xsl:template match="db:section/db:title"><h2><xsl:apply-templates/></h2></xsl:template>
  <xsl:template match="db:para"><p><xsl:apply-templates/></p></xsl:template>
  <xsl:template match="db:literal | db:filename | db:command"><code><xsl:apply-templates/></code></xsl:template>
  <xsl:template match="db:programlisting"><pre><xsl:apply-templates/></pre></xsl:template>
  <xsl:template match="db:link"><a href="{@xlink:href}"><xsl:apply-templates/></a></xsl:template>
  <xsl:template match="db:variablelist"><dl><xsl:apply-templates select="db:varlistentry"/></dl></xsl:template>
  <xsl:template match="db:varlistentry"><dt><xsl:apply-templates select="db:term/node()"/></dt><dd><xsl:apply-templates select="db:listitem/db:para/node()"/></dd></xsl:template>
  <xsl:template match="db:informaltable">
    <div class="scroll"><table>
      <thead><tr><xsl:for-each select="db:thead/db:row/db:entry"><th scope="col"><xsl:apply-templates/></th></xsl:for-each></tr></thead>
      <tbody><xsl:for-each select="db:tbody/db:row"><tr><xsl:for-each select="db:entry"><td><xsl:apply-templates/></td></xsl:for-each></tr></xsl:for-each></tbody>
    </table></div>
  </xsl:template>

  <!-- ── live lists ── -->
  <xsl:template match="desk | topics">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Topics</xsl:with-param>
      <xsl:with-param name="body">
        <xsl:apply-templates select="self::topics | topics" mode="list"/>
        <xsl:apply-templates select="results" mode="list"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="topics" mode="list">
    <xsl:variable name="open" select="topic[@live='no' and (@status='To do' or @status='Active')]"/>
    <h2>Live</h2>
    <xsl:choose>
      <xsl:when test="topic[@live='yes']">
        <ul class="list">
          <xsl:apply-templates select="topic[@next='yes']"/>
          <xsl:apply-templates select="topic[@live='yes' and @next='no']"/>
        </ul>
      </xsl:when>
      <xsl:otherwise><p>Nothing has a live mandate. Send a signal to give one strength.</p></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$open">
      <h2>Parked</h2>
      <p>These wait until their mandate has strength above 0. Only you can give it, in the terminal.</p>
      <ul class="list">
        <xsl:for-each select="$open">
          <li>
            <div><span class="name"><xsl:value-of select="."/></span><p><xsl:value-of select="@stream"/></p></div>
            <p class="side"><code>singine signal <xsl:value-of select="translate(@mandate, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')"/> 1</code></p>
          </li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

  <xsl:template match="topics/topic">
    <li>
      <xsl:if test="@next='yes'"><xsl:attribute name="class">next</xsl:attribute></xsl:if>
      <div>
        <xsl:if test="@next='yes'"><p><strong>Work on this now</strong></p></xsl:if>
        <span class="name"><xsl:value-of select="."/></span>
        <p><xsl:value-of select="@stream"/><xsl:if test="@recurrence != ''">, <xsl:value-of select="@recurrence"/></xsl:if></p>
        <xsl:if test="$hub">
          <form method="post" action="/act">
            <input type="hidden" name="topic" value="{@id}"/>
            <xsl:for-each select="../actions/action">
              <button name="action" value="{@name}"><xsl:value-of select="."/></button>
            </xsl:for-each>
          </form>
        </xsl:if>
      </div>
      <p class="side">Mandate: <xsl:value-of select="@mandate"/><br/>Strength: <xsl:value-of select="@strength"/><br/>Added <xsl:call-template name="time"><xsl:with-param name="t" select="@added"/></xsl:call-template><br/>Id: <code><xsl:value-of select="@id"/></code></p>
    </li>
  </xsl:template>

  <xsl:template match="results" mode="list">
    <xsl:if test="result">
      <h2>Results</h2>
      <ul class="list">
        <xsl:for-each select="result">
          <li><div>
            <a class="name" href="/results/{@mandate}"><xsl:value-of select="@label"/></a>
            <p><xsl:value-of select="summary"/></p>
          </div>
          <p class="side"><xsl:value-of select="topic"/><br/><xsl:call-template name="time"><xsl:with-param name="t" select="@finished"/></xsl:call-template></p></li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

  <xsl:template match="documents" mode="list">
    <xsl:choose>
      <xsl:when test="document">
        <ul class="list">
          <xsl:for-each select="document"><li><a class="name" href="{@href}"><xsl:value-of select="."/></a></li></xsl:for-each>
        </ul>
      </xsl:when>
      <xsl:otherwise><p>There are none yet.</p></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="inbox" mode="list">
    <xsl:if test="not(message)"><p>No messages yet.</p></xsl:if>
    <xsl:call-template name="messages"><xsl:with-param name="heading">Unread</xsl:with-param><xsl:with-param name="of" select="message[@state='new']"/></xsl:call-template>
    <xsl:call-template name="messages"><xsl:with-param name="heading">Read</xsl:with-param><xsl:with-param name="of" select="message[@state='read']"/></xsl:call-template>
  </xsl:template>

  <xsl:template name="messages">
    <xsl:param name="heading"/><xsl:param name="of"/>
    <xsl:if test="$of">
      <h2><xsl:value-of select="$heading"/></h2>
      <ul class="list">
        <xsl:for-each select="$of">
          <li>
            <div><a class="name" href="/inbox/{@key}"><xsl:call-template name="kind"/></a><p><xsl:value-of select="@topic"/></p></div>
            <p class="side">From <xsl:value-of select="@from"/><br/><xsl:call-template name="time"><xsl:with-param name="t" select="@time"/></xsl:call-template></p>
          </li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

  <xsl:template name="kind">
    <xsl:choose>
      <xsl:when test="@type='io.lutino.decision.requested'">Decision requested</xsl:when>
      <xsl:when test="@type='io.lutino.decision.made'">Decision made</xsl:when>
      <xsl:otherwise><xsl:value-of select="@type"/></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- ── one message ── -->
  <xsl:template match="hub/message">
    <xsl:call-template name="page">
      <xsl:with-param name="title"><xsl:call-template name="kind"/></xsl:with-param>
      <xsl:with-param name="body">
        <p class="lead"><xsl:value-of select="@topic"/></p>
        <xsl:choose>
          <xsl:when test="payload"><pre><xsl:value-of select="payload"/></pre></xsl:when>
          <xsl:otherwise><p>The payload is <xsl:value-of select="@datacontenttype"/> and is not shown here.</p></xsl:otherwise>
        </xsl:choose>
        <p><a href="/inbox/{@key}/data">Download the payload</a></p>
        <xsl:if test="@decide='yes'">
          <form method="post" action="/inbox/{@key}/decision">
            <button name="decision" value="approve">Approve</button>
            <button name="decision" value="reject">Reject</button>
            <button name="decision" value="defer">Defer</button>
          </form>
        </xsl:if>
        <h2>Authority</h2>
        <dl>
          <dt>From</dt><dd><xsl:value-of select="@from"/>, signature checked on arrival</dd>
          <dt>Mandate</dt><dd><xsl:value-of select="@mandate"/>, strength <xsl:value-of select="@strength"/></dd>
          <dt>Vouched by</dt><dd><xsl:value-of select="@authority"/><xsl:if test="@asset">: <xsl:value-of select="@asset"/> (<xsl:value-of select="@assetstatus"/>)</xsl:if></dd>
          <dt>Written</dt><dd><xsl:call-template name="time"><xsl:with-param name="t" select="@time"/></xsl:call-template></dd>
          <dt>Message id</dt><dd><code><xsl:value-of select="@id"/></code></dd>
          <xsl:if test="@correlationid"><dt>Answers</dt><dd><code><xsl:value-of select="@correlationid"/></code></dd></xsl:if>
        </dl>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- ── what singine answers ── -->
  <xsl:template match="result">
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="@label"/>
      <xsl:with-param name="body">
        <p class="lead"><xsl:if test="@ok='no'"><xsl:attribute name="class">lead failed</xsl:attribute></xsl:if><xsl:value-of select="summary"/></p>
        <xsl:if test="table/row">
          <div class="scroll"><table>
            <thead><tr><xsl:for-each select="table/head/cell"><th scope="col"><xsl:value-of select="."/></th></xsl:for-each></tr></thead>
            <tbody><xsl:for-each select="table/row"><tr><xsl:for-each select="cell"><td><xsl:value-of select="."/></td></xsl:for-each></tr></xsl:for-each></tbody>
          </table></div>
        </xsl:if>
        <h2>Authority</h2>
        <dl>
          <dt>Topic</dt><dd><xsl:value-of select="topic"/></dd>
          <dt>Mandate</dt><dd><xsl:value-of select="topic/@mandate"/>, strength <xsl:value-of select="topic/@strength"/></dd>
          <dt>Signed as</dt><dd><code><xsl:value-of select="@mandate"/></code></dd>
          <dt>Finished</dt><dd><xsl:call-template name="time"><xsl:with-param name="t" select="@finished"/></xsl:call-template></dd>
        </dl>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="mandate">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Mandate</xsl:with-param>
      <xsl:with-param name="body">
        <dl>
          <dt>Topic</dt><dd><xsl:value-of select="topic"/></dd>
          <dt>Action</dt><dd><xsl:value-of select="@action"/></dd>
          <dt>Mandate</dt><dd><xsl:value-of select="topic/@mandate"/>, strength <xsl:value-of select="topic/@strength"/></dd>
          <dt>Signed as</dt><dd><code><xsl:value-of select="@id"/></code></dd>
          <dt>Expires</dt><dd><xsl:call-template name="time"><xsl:with-param name="t" select="@expires"/></xsl:call-template></dd>
        </dl>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="refusal">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Singine refused</xsl:with-param>
      <xsl:with-param name="body"><p class="lead failed"><xsl:value-of select="."/></p><p>Nothing was done.</p></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="waiting">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Decision saved</xsl:with-param>
      <xsl:with-param name="body"><p class="lead">It is signed but not delivered yet: <xsl:value-of select="."/>.</p><p>To try again, run <code>silkpage message retry</code>.</p></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="down">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Singine is not running</xsl:with-param>
      <xsl:with-param name="body"><p class="lead">Start it with <code>singine up</code>, then reload this page.</p></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*" priority="-1">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Something went wrong</xsl:with-param>
      <xsl:with-param name="body"><p class="lead failed"><xsl:value-of select="."/></p></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- 2026-12-17T16:28:46Z -> 2026-12-17 16:28 UTC; topic dates carry no zone -->
  <xsl:template name="time">
    <xsl:param name="t"/>
    <time datetime="{$t}"><xsl:value-of select="concat(substring($t, 1, 10), ' ', substring($t, 12, 5))"/><xsl:if test="substring($t, 20, 1) = 'Z'"> UTC</xsl:if></time>
  </xsl:template>
</xsl:stylesheet>
