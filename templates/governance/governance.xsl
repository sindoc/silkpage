<?xml version="1.0" encoding="UTF-8"?>
<!-- governance.xsl: the Decision Hub's pages.
     `silkpage serve` gives it <hub>: navigation from layout.xml, one <webpage>,
     and the live data its <?hub …?> marks refer to.
     `silkpage render` gives it what singine answers: topics, mandate, result… -->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:db="http://docbook.org/ns/docbook" xmlns:xlink="http://www.w3.org/1999/xlink"
    exclude-result-prefixes="db xlink">
  <xsl:output method="html" encoding="UTF-8" indent="no" doctype-system="about:legacy-compat"/>
  <xsl:include href="people.xsl"/>
  <xsl:include href="time.xsl"/>
  <xsl:variable name="hub" select="/hub"/>

  <xsl:template match="/hub">
    <!-- one page: the first part; the parts after it are data it uses -->
    <xsl:apply-templates select="(webpage | *[not(self::nav) and not(../webpage)])[1]"/>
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
        <link rel="stylesheet" href="/people.css"/>
        <link rel="stylesheet" href="/time.css"/>
        <script src="/governance.js" defer="defer"></script>
        <script src="/time.js" defer="defer"></script>
        <script src="/people.js" defer="defer"></script>
      </head>
      <body>
        <xsl:if test="$hub">
          <header><nav>
            <strong><xsl:value-of select="$hub/nav/@title"/></strong>
            <xsl:for-each select="$hub/nav/entry"><xsl:call-template name="entry"/></xsl:for-each>
          </nav>
          <xsl:for-each select="$hub/nav/entry[@current][entry]">
            <nav class="within" aria-label="{@title}"><xsl:for-each select=". | entry"><xsl:call-template name="entry"/></xsl:for-each></nav>
          </xsl:for-each>
          </header>
        </xsl:if>
        <main>
          <h1><xsl:for-each select="$hub/nav//entry[@current = 'yes'][1]"><xsl:call-template name="page-icon"/></xsl:for-each><xsl:value-of select="$title"/></h1>
          <xsl:copy-of select="$body"/>
        </main>
      </body>
    </html>
  </xsl:template>

  <!-- a Font Awesome solid icon, drawn by governance.css; decorative, so hidden from screen readers -->
  <xsl:template name="icon">
    <xsl:param name="name"/>
    <xsl:if test="$name != ''"><span class="icon i-{$name}" aria-hidden="true"></span></xsl:if>
  </xsl:template>

  <!-- the icon of a page of the hub, by its address -->
  <xsl:template name="page-icon">
    <xsl:param name="href" select="@href"/>
    <xsl:variable name="last" select="substring-before(substring-after(substring($href, 2), '/'), '/')"/>
    <xsl:variable name="first" select="substring-before(concat(substring($href, 2), '/'), '/')"/>
    <xsl:variable name="key"><xsl:choose><xsl:when test="$last != ''"><xsl:value-of select="$last"/></xsl:when><xsl:otherwise><xsl:value-of select="$first"/></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:call-template name="icon">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="$href = '/'">house</xsl:when>
          <xsl:when test="$key = 'people'">users</xsl:when>
          <xsl:when test="$key = 'everyone'">address-book</xsl:when>
          <xsl:when test="$key = 'collibra'">building</xsl:when>
          <xsl:when test="$key = 'others'">user-group</xsl:when>
          <xsl:when test="$key = 'dataset'">database</xsl:when>
          <xsl:when test="$key = 'time'">clock</xsl:when>
          <xsl:when test="$key = 'week'">calendar-week</xsl:when>
          <xsl:when test="$key = 'season'">leaf</xsl:when>
          <xsl:when test="$key = 'occasions'">calendar-days</xsl:when>
          <xsl:when test="$key = 'birthdays'">cake-candles</xsl:when>
          <xsl:when test="$key = 'cycles'">arrows-rotate</xsl:when>
          <xsl:when test="$key = 'entities'">shapes</xsl:when>
          <xsl:when test="$key = 'sources'">plug</xsl:when>
          <xsl:when test="$key = 'done'">circle-check</xsl:when>
          <xsl:when test="$key = 'inbox'">inbox</xsl:when>
          <xsl:when test="$key = 'documents'">file-lines</xsl:when>
          <xsl:when test="$key = 'feeds'">rss</xsl:when>
          <xsl:when test="$key = 'kafka'">bars-staggered</xsl:when>
          <xsl:when test="$key = 'messages'">envelope</xsl:when>
          <xsl:when test="$key = 'certificates'">certificate</xsl:when>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="entry">
    <a href="{@href}">
      <xsl:choose>
        <xsl:when test="@current = 'yes'"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:when>
        <xsl:when test="@current"><xsl:attribute name="class">above</xsl:attribute></xsl:when>
      </xsl:choose>
      <xsl:call-template name="page-icon"/><xsl:value-of select="@title"/><xsl:if test="@count &gt; 0"> (<xsl:value-of select="@count"/>)</xsl:if>
    </a>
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
      <xsl:when test="$what = 'sources'"><xsl:apply-templates select="$hub/sources" mode="list"/></xsl:when>
      <xsl:when test="$what = 'kafka'"><xsl:apply-templates select="$hub/kafka | $hub/unavailable | $hub/down" mode="list"/></xsl:when>
      <xsl:when test="$what = 'dataset'"><xsl:apply-templates select="$hub/dataset | $hub/down" mode="list"/></xsl:when>
      <xsl:when test="$what = 'people'"><xsl:apply-templates select="$hub/people | $hub/down" mode="list"/></xsl:when>
      <xsl:when test="starts-with($what, 'directory')"><xsl:apply-templates select="$hub/people" mode="directory"/><xsl:apply-templates select="$hub/down" mode="list"/></xsl:when>
      <xsl:when test="$what = 'time' or starts-with($what, 'time ')"><xsl:apply-templates select="$hub/time | $hub/down" mode="list"/></xsl:when>
      <xsl:when test="$what = 'feeds'"><xsl:apply-templates select="$hub/feeds" mode="list"/></xsl:when>
      <xsl:when test="$what = 'documents'"><xsl:apply-templates select="$hub/documents" mode="list"/></xsl:when>
      <xsl:when test="$hub/down"><xsl:if test="$what = 'topics'"><p class="failed">Singine is not running. Start it with <code>singine up</code>, then reload this page.</p></xsl:if></xsl:when>
      <xsl:when test="$hub/error"><xsl:if test="$what = 'topics'"><p class="failed"><xsl:value-of select="$hub/error"/></p></xsl:if></xsl:when>
      <xsl:when test="$what = 'topics'"><xsl:apply-templates select="$hub/desk/topics" mode="list"/></xsl:when>
      <xsl:when test="$what = 'done'"><xsl:apply-templates select="$hub/desk/topics" mode="done"/></xsl:when>
      <xsl:when test="$what = 'results'"><xsl:apply-templates select="$hub/desk/results" mode="list"/></xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="db:section"><section><xsl:apply-templates/></section></xsl:template>
  <xsl:template match="db:section/db:title"><h2><xsl:apply-templates/></h2></xsl:template>
  <xsl:template match="db:section/db:section/db:title"><h3><xsl:apply-templates/></h3></xsl:template>
  <xsl:template match="db:para[@role='exit']"><p class="exit"><strong>Exit: </strong><xsl:apply-templates/></p></xsl:template>
  <xsl:template match="db:emphasis[@role='strong']"><strong><xsl:apply-templates/></strong></xsl:template>
  <xsl:template match="db:emphasis"><em><xsl:apply-templates/></em></xsl:template>
  <xsl:template match="db:itemizedlist"><ul><xsl:apply-templates/></ul></xsl:template>
  <xsl:template match="db:orderedlist"><ol><xsl:apply-templates/></ol></xsl:template>
  <xsl:template match="db:listitem"><li><xsl:apply-templates/></li></xsl:template>
  <xsl:template match="db:listitem/db:para"><p><xsl:apply-templates/></p></xsl:template>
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
    <xsl:variable name="attention" select="topic[@live='yes']"/>
    <xsl:variable name="back" select="topic[@scheduled='yes']"/>
    <xsl:variable name="parked" select="topic[@live='no' and not(@scheduled='yes') and (@status='To do' or @status='Active')]"/>
    <h2>Needs attention</h2>
    <xsl:choose>
      <xsl:when test="$attention">
        <ul class="list">
          <xsl:apply-templates select="$attention[@next='yes']"/>
          <xsl:apply-templates select="$attention[not(@next='yes')]"/>
        </ul>
      </xsl:when>
      <xsl:otherwise><p>Nothing needs attention: no open topic has a mandate with strength.</p></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$back">
      <h2>Coming back</h2>
      <p>Recurring topics, done for now.</p>
      <ul class="list"><xsl:apply-templates select="$back"/></ul>
    </xsl:if>
    <xsl:if test="$parked">
      <h2>Parked</h2>
      <p>These wait until their mandate has strength above 0. Only you can give it, in the terminal.</p>
      <ul class="list"><xsl:apply-templates select="$parked"/></ul>
    </xsl:if>
    <p class="side"><a href="/sources/">Sources</a>: items from your feeds and Dropbox that could become topics. <a href="/done/">Done</a>: <xsl:value-of select="count(topic[@status='Done'])"/> topics.</p>
  </xsl:template>

  <xsl:template match="topics/topic">
    <li>
      <xsl:if test="@next='yes'"><xsl:attribute name="class">next</xsl:attribute></xsl:if>
      <div>
        <xsl:if test="@next='yes'"><p><strong>Work on this now</strong></p></xsl:if>
        <a class="name" href="/topics/{@id}/"><xsl:value-of select="."/></a>
        <p><xsl:value-of select="@stream"/><xsl:if test="@nextaction">. Next: <xsl:value-of select="@nextaction"/></xsl:if></p>
      </div>
      <p class="side">
        <xsl:choose>
          <xsl:when test="@scheduled='yes'">Back on <xsl:value-of select="@due"/></xsl:when>
          <xsl:when test="@status='Done'">Done</xsl:when>
          <xsl:when test="@live='no'"><code>singine signal <xsl:value-of select="translate(@mandate, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz')"/> 1</code></xsl:when>
          <xsl:otherwise>Mandate <xsl:value-of select="@mandate"/>, strength <xsl:value-of select="@strength"/></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="@recurrence != ''"><br/>Recurs <xsl:value-of select="@recurrence"/></xsl:if>
        <xsl:if test="@last"><br/>Last change <xsl:call-template name="time"><xsl:with-param name="t" select="@last"/></xsl:call-template></xsl:if>
      </p>
    </li>
  </xsl:template>

  <xsl:template match="topics" mode="done">
    <xsl:choose>
      <xsl:when test="topic[@status='Done']"><ul class="list"><xsl:apply-templates select="topic[@status='Done']"/></ul></xsl:when>
      <xsl:otherwise><p>No topic is done yet.</p></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- one topic: what it is, moving it forward, and what happened -->
  <xsl:template match="hub/topic">
    <xsl:variable name="id" select="@id"/>
    <xsl:variable name="open" select="@status='To do' or @status='Active'"/>
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="title"/>
      <xsl:with-param name="body">
        <p class="lead">
          <xsl:value-of select="stream"/>.
          <xsl:choose>
            <xsl:when test="@status='Done'">Done.</xsl:when>
            <xsl:when test="@scheduled='yes'">Done for now; back on <xsl:value-of select="@due"/>.</xsl:when>
            <xsl:when test="@pick='yes'"><strong>Needs attention: work on this now.</strong></xsl:when>
            <xsl:when test="@live='yes'"><strong>Needs attention.</strong></xsl:when>
            <xsl:otherwise>Parked: the mandate <xsl:value-of select="mandate"/> has no strength.</xsl:otherwise>
          </xsl:choose>
        </p>
        <dl>
          <dt>Mandate</dt><dd><xsl:value-of select="mandate"/>, strength <xsl:value-of select="@strength"/></dd>
          <xsl:if test="next"><dt>Next action</dt><dd><xsl:value-of select="next"/></dd></xsl:if>
          <dt>Recurs</dt><dd><xsl:choose><xsl:when test="@recurrence"><xsl:value-of select="@recurrence"/></xsl:when><xsl:otherwise>No: done is done</xsl:otherwise></xsl:choose></dd>
          <xsl:if test="source"><dt>From</dt><dd><xsl:apply-templates select="source"/></dd></xsl:if>
          <dt>Added</dt><dd><xsl:value-of select="translate(@added, 'T', ' ')"/></dd>
          <dt>Id</dt><dd><code><xsl:value-of select="@id"/></code></dd>
        </dl>
        <xsl:if test="steps/step">
          <h2>Steps</h2>
          <ol class="steps">
            <xsl:for-each select="steps/step">
              <li>
                <xsl:if test="@status='done'"><xsl:attribute name="class">done</xsl:attribute></xsl:if>
                <xsl:apply-templates/>
                <span class="side">
                  <xsl:text> · </xsl:text><xsl:choose><xsl:when test="@status='done'">Done<xsl:if test="@done">, <xsl:value-of select="@done"/></xsl:if>.</xsl:when><xsl:otherwise>To build.</xsl:otherwise></xsl:choose>
                  <xsl:if test="@unblocks"> Unblocks <xsl:value-of select="@unblocks"/>.</xsl:if>
                  <xsl:if test="@writes"> Writes to Dropbox: <xsl:value-of select="@writes"/>.</xsl:if>
                </span>
              </li>
            </xsl:for-each>
          </ol>
        </xsl:if>
        <xsl:if test="$open and not(@scheduled='yes')">
          <h2>Move it forward</h2>
          <form method="post" action="/topics/{@id}/note" class="note">
            <label for="note">What moved</label>
            <textarea id="note" name="note" rows="3"></textarea>
            <label for="next">Next action</label>
            <input id="next" name="next" value="{next}"/>
            <button>Record progress</button>
          </form>
          <form method="post" action="/topics/{@id}/done">
            <button>
              <xsl:choose>
                <xsl:when test="@recurrence">Done for now: it comes back <xsl:value-of select="@recurrence"/></xsl:when>
                <xsl:otherwise>Done</xsl:otherwise>
              </xsl:choose>
            </button>
          </form>
          <xsl:if test="@live='yes' and $hub/desk/topics/actions/action">
            <p class="side">Ask singine, under this topic's mandate:</p>
            <form method="post" action="/act">
              <input type="hidden" name="topic" value="{@id}"/>
              <xsl:for-each select="$hub/desk/topics/actions/action">
                <button name="action" value="{@name}"><xsl:value-of select="."/></button>
              </xsl:for-each>
            </form>
          </xsl:if>
        </xsl:if>
        <xsl:call-template name="topic-dates"/>
        <xsl:if test="$hub/inbox/message[@subject=$id]">
          <h2>Messages</h2>
          <ul class="list">
            <xsl:for-each select="$hub/inbox/message[@subject=$id]">
              <li><div><a class="name" href="/inbox/{@key}"><xsl:call-template name="kind"/></a><p>From <xsl:value-of select="@from"/></p></div>
                <p class="side"><xsl:value-of select="@state"/><br/><xsl:call-template name="time"><xsl:with-param name="t" select="@time"/></xsl:call-template></p></li>
            </xsl:for-each>
          </ul>
        </xsl:if>
        <xsl:variable name="title" select="title"/>
        <xsl:if test="$hub/desk/results/result[topic=$title]">
          <h2>Results</h2>
          <ul class="list">
            <xsl:for-each select="$hub/desk/results/result[topic=$title]">
              <li><div><a class="name" href="/results/{@mandate}"><xsl:value-of select="@label"/></a><p><xsl:value-of select="summary"/></p></div>
                <p class="side"><xsl:call-template name="time"><xsl:with-param name="t" select="@finished"/></xsl:call-template></p></li>
            </xsl:for-each>
          </ul>
        </xsl:if>
        <xsl:if test="content/*">
          <div class="prose topic-text"><xsl:apply-templates select="content/*"/></div>
        </xsl:if>
        <h2>Progress</h2>
        <ol class="log">
          <xsl:for-each select="log/entry">
            <xsl:sort select="@at" order="descending"/>
            <li><xsl:call-template name="time"><xsl:with-param name="t" select="@at"/></xsl:call-template>: <xsl:value-of select="."/></li>
          </xsl:for-each>
        </ol>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="source">
    <xsl:variable name="rest" select="substring-after(@ref, ':')"/>
    <xsl:choose>
      <xsl:when test="@kind='feed'"><a href="/feeds/{$rest}/"><xsl:value-of select="."/></a></xsl:when>
      <xsl:when test="@kind='kafka'"><a href="/kafka/{$rest}/">Kafka <xsl:value-of select="$rest"/></a></xsl:when>
      <xsl:when test="@kind='person'"><a href="/people/{$rest}/"><xsl:value-of select="."/></a></xsl:when>
      <xsl:otherwise><xsl:value-of select="."/></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="@href != ''"> (<a href="{@href}">original</a>)</xsl:if>
  </xsl:template>

  <!-- make a topic of an item: on Sources, on a feed item, on a Kafka record -->
  <xsl:template name="make-topic">
    <xsl:param name="title"/><xsl:param name="stream"/><xsl:param name="kind"/>
    <xsl:param name="ref"/><xsl:param name="href" select="''"/><xsl:param name="edit" select="false()"/>
    <xsl:variable name="topics" select="$hub/desk/topics/topic"/>
    <xsl:choose>
      <xsl:when test="$topics[@sourceref=$ref]">
        <p class="side">Already a topic: <a href="/topics/{$topics[@sourceref=$ref]/@id}/"><xsl:value-of select="$topics[@sourceref=$ref]"/></a></p>
      </xsl:when>
      <xsl:when test="not($topics)"><p class="side">Start singine to make topics: <code>singine up</code></p></xsl:when>
      <xsl:otherwise>
        <form method="post" action="/topics" class="follow">
          <xsl:choose>
            <xsl:when test="$edit"><label>Topic <input name="title" value="{$title}" required="required"/></label></xsl:when>
            <xsl:otherwise><input type="hidden" name="title" value="{$title}"/></xsl:otherwise>
          </xsl:choose>
          <input type="hidden" name="stream" value="{$stream}"/>
          <input type="hidden" name="kind" value="{$kind}"/>
          <input type="hidden" name="ref" value="{$ref}"/>
          <input type="hidden" name="href" value="{$href}"/>
          <input type="hidden" name="label" value="{$title}"/>
          <select name="mandate" aria-label="Mandate">
            <xsl:for-each select="$topics[not(@mandate = preceding-sibling::topic/@mandate)]">
              <xsl:sort select="@strength" data-type="number" order="descending"/>
              <option value="{@mandate}"><xsl:value-of select="@mandate"/> (strength <xsl:value-of select="@strength"/>)</option>
            </xsl:for-each>
          </select>
          <select name="recurrence" aria-label="Recurs">
            <option value="">Once</option><option value="weekly">Weekly</option><option value="monthly">Monthly</option>
          </select>
          <button>Make it a topic</button>
        </form>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="sources" mode="list">
    <xsl:if test="not(feed)"><p>You follow no feeds yet. Follow one on <a href="/feeds/">Feeds</a>; Dropbox's 00-RAW is <code>singine:/sources/dropbox.atom</code>.</p></xsl:if>
    <xsl:for-each select="feed">
      <xsl:variable name="feed" select="."/>
      <h2><a href="/feeds/{@key}/"><xsl:value-of select="@title"/></a></h2>
      <xsl:if test="@error != ''"><p class="failed">Last try: <xsl:value-of select="@error"/></p></xsl:if>
      <xsl:choose>
        <xsl:when test="item">
          <p class="side"><xsl:value-of select="@waiting"/> item<xsl:if test="@waiting != 1">s</xsl:if> not yet topics<xsl:if test="@waiting &gt; count(item)">; the newest <xsl:value-of select="count(item)"/> are here</xsl:if>.</p>
          <ul class="list">
            <xsl:for-each select="item">
              <li>
                <div>
                  <a class="name" href="/feeds/{$feed/@key}/{@key}/"><xsl:value-of select="@title"/></a>
                  <p><xsl:value-of select="summary"/></p>
                  <xsl:call-template name="make-topic">
                    <xsl:with-param name="title" select="@title"/><xsl:with-param name="stream" select="$feed/@title"/>
                    <xsl:with-param name="kind">feed</xsl:with-param><xsl:with-param name="ref" select="@ref"/>
                    <xsl:with-param name="href" select="@link"/>
                  </xsl:call-template>
                  <form method="post" action="/sources/dismiss"><input type="hidden" name="ref" value="{@ref}"/><button>Not a topic</button></form>
                </div>
                <p class="side"><xsl:call-template name="time"><xsl:with-param name="t" select="@date"/></xsl:call-template><xsl:if test="@duration != ''"><br/><xsl:value-of select="@duration"/> of audio</xsl:if></p>
              </li>
            </xsl:for-each>
          </ul>
        </xsl:when>
        <xsl:otherwise><p>Every item is a topic, or set aside.</p></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <p class="side">Records on Kafka become topics from their own page, under <a href="/kafka/">Kafka</a>.</p>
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
          <xsl:if test="@kafka"><dt>From Kafka</dt><dd><a href="/kafka/{@kafka}/"><xsl:value-of select="@kafka"/></a></dd></xsl:if>
          <xsl:if test="@correlationid"><dt>Answers</dt><dd><code><xsl:value-of select="@correlationid"/></code></dd></xsl:if>
        </dl>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- ── kafka: what singine reads ── -->
  <xsl:template match="kafka" mode="list">
    <xsl:choose>
      <xsl:when test="topic">
        <ul class="list">
          <xsl:for-each select="topic">
            <li>
              <div><a class="name" href="/kafka/{@name}/"><xsl:value-of select="@name"/></a>
                <p><xsl:value-of select="@partitions"/> partition<xsl:if test="@partitions != 1">s</xsl:if></p></div>
              <p class="side"><xsl:value-of select="@records"/> record<xsl:if test="@records != 1">s</xsl:if> kept</p>
            </li>
          </xsl:for-each>
        </ul>
      </xsl:when>
      <xsl:otherwise><p>The broker has no topics yet. Write a record with <code>singine kafka send TOPIC FILE</code>.</p></xsl:otherwise>
    </xsl:choose>
    <p class="side">Broker <code><xsl:value-of select="@bootstrap"/></code>, read by singine without a consumer group: reading here moves no one's offsets.</p>
  </xsl:template>

  <xsl:template match="unavailable" mode="list"><p class="failed"><xsl:value-of select="."/></p></xsl:template>
  <xsl:template match="down" mode="list"><p class="failed">Singine is not running. Start it with <code>singine up</code>, then reload this page.</p></xsl:template>

  <xsl:template match="hub/unavailable">
    <xsl:call-template name="page">
      <xsl:with-param name="title">Kafka is not reachable</xsl:with-param>
      <xsl:with-param name="body"><p class="lead failed"><xsl:value-of select="."/></p></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="hub/records">
    <xsl:variable name="shown" select="count(record)"/>
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="@topic"/>
      <xsl:with-param name="body">
        <p class="lead">Partition <xsl:value-of select="@partition"/>: offsets <xsl:value-of select="@begin"/> to <xsl:value-of select="@end - 1"/><xsl:if test="@end = @begin"> (empty)</xsl:if>. Newest first.</p>
        <xsl:if test="@partitions &gt; 1">
          <nav class="pages" aria-label="Partitions">Partitions: <xsl:call-template name="partitions"><xsl:with-param name="n" select="0"/></xsl:call-template></nav>
        </xsl:if>
        <xsl:if test="not(record)"><p>No records to show here.</p></xsl:if>
        <ul class="list">
          <xsl:for-each select="record">
            <xsl:sort select="@offset" data-type="number" order="descending"/>
            <li>
              <div>
                <a class="name" href="/kafka/{../@topic}/{../@partition}/{@offset}/">Offset <xsl:value-of select="@offset"/></a>
                <p><xsl:choose>
                  <xsl:when test="@tombstone">Tombstone: the key was deleted.</xsl:when>
                  <xsl:when test="value"><xsl:value-of select="value"/><xsl:if test="value/@cut">…</xsl:if></xsl:when>
                  <xsl:otherwise><xsl:value-of select="@size"/> bytes of <xsl:value-of select="@type"/></xsl:otherwise>
                </xsl:choose></p>
              </div>
              <p class="side"><xsl:call-template name="time"><xsl:with-param name="t" select="@time"/></xsl:call-template><xsl:if test="@key"><br/>Key <code><xsl:value-of select="@key"/></code></xsl:if><br/><xsl:value-of select="@type"/></p>
            </li>
          </xsl:for-each>
        </ul>
        <nav class="pages" aria-label="Pages">
          <xsl:if test="@offset &gt; @begin">
            <a href="?partition={@partition}&amp;offset={(@offset - @limit) * (@offset - @limit &gt; @begin) + @begin * not(@offset - @limit &gt; @begin)}">Older</a>
          </xsl:if>
          <xsl:if test="@offset + $shown &lt; @end">
            <a href="?partition={@partition}&amp;offset={@offset + $shown}">Newer</a>
            <a href="?partition={@partition}">Latest</a>
          </xsl:if>
        </nav>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="partitions">
    <xsl:param name="n"/>
    <xsl:if test="$n &lt; @partitions">
      <a href="?partition={$n}"><xsl:if test="$n = @partition"><xsl:attribute name="aria-current">page</xsl:attribute></xsl:if><xsl:value-of select="$n"/></a>
      <xsl:text> </xsl:text>
      <xsl:call-template name="partitions"><xsl:with-param name="n" select="$n + 1"/></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="hub/record">
    <xsl:variable name="live" select="$hub/desk/topics/topic[@live='yes']"/>
    <xsl:call-template name="page">
      <xsl:with-param name="title">Offset <xsl:value-of select="@offset"/></xsl:with-param>
      <xsl:with-param name="body">
        <p class="lead"><a href="/kafka/{@topic}/?partition={@partition}"><xsl:value-of select="@topic"/></a>, partition <xsl:value-of select="@partition"/></p>
        <dl>
          <dt>Written</dt><dd><xsl:call-template name="time"><xsl:with-param name="t" select="@time"/></xsl:call-template> (<xsl:value-of select="@timestamptype"/> time)</dd>
          <xsl:if test="@key"><dt>Key</dt><dd><code><xsl:value-of select="@key"/></code></dd></xsl:if>
          <dt>Value</dt><dd><xsl:value-of select="@size"/> bytes of <xsl:value-of select="@type"/></dd>
          <xsl:for-each select="header"><dt>Header <code><xsl:value-of select="@name"/></code></dt><dd><code><xsl:value-of select="."/></code></dd></xsl:for-each>
        </dl>
        <xsl:choose>
          <xsl:when test="@tombstone"><p>This record is a tombstone: it deletes its key and has no value.</p></xsl:when>
          <xsl:when test="value">
            <pre><xsl:value-of select="value"/></pre>
            <xsl:if test="value/@cut"><p class="side">Only the first 64 KB are shown.</p></xsl:if>
          </xsl:when>
          <xsl:otherwise><p>The value is not text, so it is not shown here.</p></xsl:otherwise>
        </xsl:choose>
        <p><a href="/kafka/{@topic}/{@partition}/{@offset}/value">Download the value</a></p>
        <h2>Make it a topic</h2>
        <xsl:call-template name="make-topic">
          <xsl:with-param name="title" select="concat(@topic, ' ', @partition, '/', @offset)"/>
          <xsl:with-param name="stream" select="concat('Kafka ', @topic)"/>
          <xsl:with-param name="kind">kafka</xsl:with-param>
          <xsl:with-param name="ref" select="concat('kafka:', @topic, '/', @partition, '/', @offset)"/>
          <xsl:with-param name="edit" select="true()"/>
        </xsl:call-template>
        <h2>Bring it to a decision</h2>
        <xsl:choose>
          <xsl:when test="@tombstone"><p>A tombstone has nothing to decide on.</p></xsl:when>
          <xsl:when test="$live">
            <p>Singine signs the record's value under the mandate of the topic you choose, and sends it to this inbox as a decision request.</p>
            <form method="post" action="/kafka/forward" class="follow">
              <input type="hidden" name="topic" value="{@topic}"/>
              <input type="hidden" name="partition" value="{@partition}"/>
              <input type="hidden" name="offset" value="{@offset}"/>
              <label for="about">Topic</label>
              <select id="about" name="about">
                <xsl:for-each select="$live"><option value="{@id}"><xsl:value-of select="."/> (<xsl:value-of select="@mandate"/>)</option></xsl:for-each>
              </select>
              <button>Ask for a decision</button>
            </form>
          </xsl:when>
          <xsl:otherwise><p>No topic is live, so nothing can be brought to a decision. A mandate gets strength in the terminal: <code>singine signal MANDATE 1</code>.</p></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- ── feeds ── -->
  <xsl:template match="feeds" mode="list">
    <form method="post" action="/feeds" class="follow">
      <label for="feed-url">Feed address</label>
      <input id="feed-url" name="url" type="url" required="required" placeholder="https://example.com/feed.xml"/>
      <button>Follow</button>
    </form>
    <xsl:choose>
      <xsl:when test="feed">
        <ul class="list">
          <xsl:for-each select="feed">
            <li>
              <div class="pictured">
                <xsl:call-template name="picture"/>
                <div>
                  <a class="name" href="/feeds/{@key}/"><xsl:value-of select="@title"/></a>
                  <p><xsl:value-of select="@url"/></p>
                  <xsl:if test="@error != ''"><p class="failed">Last try: <xsl:value-of select="@error"/></p></xsl:if>
                </div>
              </div>
              <p class="side"><xsl:value-of select="@count"/> items<xsl:if test="@updated != ''"><br/>Latest <xsl:call-template name="time"><xsl:with-param name="t" select="@updated"/></xsl:call-template></xsl:if></p>
            </li>
          </xsl:for-each>
        </ul>
      </xsl:when>
      <xsl:otherwise><p>You follow no feeds yet. Paste the address of an RSS or Atom feed above.</p></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="picture">
    <xsl:if test="@image != ''"><img class="picture" src="{@image}" alt="" width="64" height="64"/></xsl:if>
  </xsl:template>

  <xsl:template match="hub/feed">
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="@title"/>
      <xsl:with-param name="body">
        <div class="pictured">
          <xsl:call-template name="picture"/>
          <div class="prose"><xsl:copy-of select="description/node()"/></div>
        </div>
        <p class="side"><xsl:value-of select="@format"/> feed, fetched <xsl:call-template name="time"><xsl:with-param name="t" select="@fetched"/></xsl:call-template><xsl:if test="@link != ''">. <a href="{@link}">Website</a></xsl:if></p>
        <xsl:if test="@error != ''"><p class="failed">This is what SilkPage had before. Fetching it again failed: <xsl:value-of select="@error"/></p></xsl:if>
        <form method="post" action="/feeds/{@key}/refresh">
          <button>Fetch again</button>
          <button formaction="/feeds/{@key}/remove">Stop following</button>
        </form>
        <h2>Items</h2>
        <xsl:if test="not(item)"><p>The feed is empty.</p></xsl:if>
        <ul class="list">
          <xsl:for-each select="item">
            <li>
              <div>
                <a class="name" href="/feeds/{../@key}/{@key}/"><xsl:value-of select="@title"/></a>
                <p><xsl:value-of select="summary"/></p>
              </div>
              <p class="side"><xsl:call-template name="time"><xsl:with-param name="t" select="@date"/></xsl:call-template><xsl:if test="@duration != ''"><br/><xsl:value-of select="@duration"/> of audio</xsl:if></p>
            </li>
          </xsl:for-each>
        </ul>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="hub/entry">
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="@title"/>
      <xsl:with-param name="body">
        <p class="lead"><a href="/feeds/{@feed}/"><xsl:value-of select="@feedtitle"/></a></p>
        <div class="pictured">
          <xsl:call-template name="picture"/>
          <dl>
            <xsl:if test="@date != ''"><dt>Published</dt><dd><xsl:call-template name="time"><xsl:with-param name="t" select="@date"/></xsl:call-template></dd></xsl:if>
            <xsl:if test="@author != ''"><dt>By</dt><dd><xsl:value-of select="@author"/></dd></xsl:if>
            <xsl:if test="@duration != ''"><dt>Length</dt><dd><xsl:value-of select="@duration"/></dd></xsl:if>
          </dl>
        </div>
        <xsl:if test="@audio != ''">
          <audio controls="controls" preload="none" src="{@audio}"></audio>
          <p class="side"><a href="{@audio}">Download the audio</a><xsl:if test="@transcript != ''"> · <a href="{@transcript}">Transcript</a></xsl:if></p>
        </xsl:if>
        <div class="prose"><xsl:copy-of select="content/node()"/></div>
        <xsl:if test="@link != ''"><p><a href="{@link}">Read it where it was published</a></p></xsl:if>
        <h2>Make it a topic</h2>
        <xsl:call-template name="make-topic">
          <xsl:with-param name="title" select="@title"/><xsl:with-param name="stream" select="@feedtitle"/>
          <xsl:with-param name="kind">feed</xsl:with-param><xsl:with-param name="ref" select="@ref"/>
          <xsl:with-param name="href" select="@link"/><xsl:with-param name="edit" select="true()"/>
        </xsl:call-template>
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
