<?xml version="1.0" encoding="UTF-8"?>
<!-- people.xsl: the people dataset as semantic HTML; governance.xsl includes it.
       <people> in the hub   a list, where its page has <?hub people?>; on its own, one person
                             a directory with contact details, where it has
                             <?hub directory?>, <?hub directory worked=Acme?> or never=Acme
       <people> alone        that directory as a file (silkpage people)
       <dataset>             where its page has <?hub dataset?>
     A person is an <article> with schema.org's Person in its microdata. people.css has the looks. -->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="initial" match="people/person" use="@initial"/>
  <xsl:key name="year" match="people/person" use="substring(@connected, 1, 4)"/>

  <!-- ── a list ── -->
  <xsl:template match="people" mode="list">
    <xsl:variable name="people" select="."/>
    <xsl:choose>
      <xsl:when test="not(@linkedin or @contacts)">
        <p>No one is here yet. Ask LinkedIn for a copy of your data (Settings, Data privacy, Get a copy of your data, Connections) and export your contacts as a vCard file. Put both in a folder, then, in the terminal:</p>
        <pre>singine people import FOLDER</pre>
      </xsl:when>
      <xsl:otherwise>
        <form method="get" action="/people/" class="follow" role="search">
          <input type="search" name="q" value="{@q}" placeholder="Name, company, position, group, note" aria-label="Search people"/>
          <select name="show" aria-label="Show">
            <xsl:for-each select="count">
              <option value="{@show}"><xsl:if test="@show = $people/@show"><xsl:attribute name="selected">selected</xsl:attribute></xsl:if><xsl:call-template name="show"/> (<xsl:value-of select="@n"/>)</option>
            </xsl:for-each>
          </select>
          <select name="sort" aria-label="Order">
            <xsl:call-template name="order"><xsl:with-param name="value">name</xsl:with-param><xsl:with-param name="label">By name</xsl:with-param></xsl:call-template>
            <xsl:call-template name="order"><xsl:with-param name="value">connected</xsl:with-param><xsl:with-param name="label">Latest connection</xsl:with-param></xsl:call-template>
            <xsl:call-template name="order"><xsl:with-param name="value">oldest</xsl:with-param><xsl:with-param name="label">Earliest connection</xsl:with-param></xsl:call-template>
            <xsl:call-template name="order"><xsl:with-param name="value">messages</xsl:with-param><xsl:with-param name="label">Most messages</xsl:with-param></xsl:call-template>
            <xsl:call-template name="order"><xsl:with-param name="value">touch</xsl:with-param><xsl:with-param name="label">Latest message</xsl:with-param></xsl:call-template>
          </select>
          <xsl:for-each select="@company | @position | @since | @until | @issue | @worked | @never"><input type="hidden" name="{name()}" value="{.}"/></xsl:for-each>
          <button>Search</button>
        </form>
        <p role="status"><strong><xsl:value-of select="@found"/></strong> found<xsl:call-template name="conditions"/>.<xsl:if test="@q or @company or @position or @since or @until or @issue or @worked or @never"><xsl:text> </xsl:text><a href="/people/">Clear the search</a></xsl:if></p>
        <xsl:if test="company">
          <nav class="pages side" aria-label="Companies">
            <xsl:for-each select="company"><a href="?{@query}"><xsl:value-of select="."/> (<xsl:value-of select="@n"/>)</a></xsl:for-each>
          </nav>
        </xsl:if>
        <ul class="list">
          <xsl:for-each select="person">
            <li>
              <div class="pictured-person"><xsl:call-template name="face"/><div><a class="name" href="/people/{@id}/"><xsl:value-of select="@name"/></a><p><xsl:call-template name="work"/></p></div></div>
              <p class="side">
                <xsl:choose>
                  <xsl:when test="@email and @phone">Email and phone</xsl:when>
                  <xsl:when test="@email">Email</xsl:when>
                  <xsl:when test="@phone">Phone</xsl:when>
                  <xsl:when test="@linkedin">LinkedIn only</xsl:when>
                  <xsl:otherwise>No contact details</xsl:otherwise>
                </xsl:choose>
                <xsl:if test="@connected"><br/>Connected <time datetime="{@connected}"><xsl:value-of select="@connected"/></time></xsl:if>
                <xsl:if test="@messages"><br/><xsl:value-of select="@messages"/> message<xsl:if test="@messages &gt; 1">s</xsl:if>, last <time datetime="{@last}"><xsl:value-of select="@last"/></time></xsl:if>
                <xsl:if test="@match = 'likely'"><br/><span class="doubt">Joined by name only</span></xsl:if>
                <xsl:if test="@possible"><br/><span class="doubt"><xsl:value-of select="@possible"/> possible match<xsl:if test="@possible &gt; 1">es</xsl:if></span></xsl:if>
              </p>
            </li>
          </xsl:for-each>
        </ul>
        <nav class="pages" aria-label="Pages">
          <xsl:if test="@offset &gt; 0"><a rel="prev" href="?{@query}&amp;offset={(@offset - @limit) * (@offset &gt; @limit)}">Previous</a></xsl:if>
          <xsl:if test="@offset + @limit &lt; @found"><a rel="next" href="?{@query}&amp;offset={@offset + @limit}">Next</a></xsl:if>
        </nav>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="order">
    <xsl:param name="value"/><xsl:param name="label"/>
    <option value="{$value}"><xsl:if test="@sort = $value"><xsl:attribute name="selected">selected</xsl:attribute></xsl:if><xsl:value-of select="$label"/></option>
  </xsl:template>

  <xsl:template name="show">
    <xsl:choose>
      <xsl:when test="@show = 'all'">Everyone</xsl:when>
      <xsl:when test="@show = 'linkedin'">On LinkedIn</xsl:when>
      <xsl:when test="@show = 'contacts'">In my contacts</xsl:when>
      <xsl:when test="@show = 'both'">In both</xsl:when>
      <xsl:when test="@show = 'check'">Matches to check</xsl:when>
      <xsl:when test="@show = 'phone'">With a phone number</xsl:when>
      <xsl:when test="@show = 'email'">With an email address</xsl:when>
      <xsl:when test="@show = 'unreachable'">Without email or phone</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="conditions">
    <xsl:if test="@company"> at <xsl:value-of select="@company"/></xsl:if>
    <xsl:if test="@worked">, at <xsl:value-of select="@worked"/> now or before</xsl:if>
    <xsl:if test="@never">, never at <xsl:value-of select="@never"/></xsl:if>
    <xsl:if test="@position">, position <xsl:value-of select="@position"/></xsl:if>
    <xsl:if test="@since">, connected since <xsl:value-of select="@since"/></xsl:if>
    <xsl:if test="@until">, connected until <xsl:value-of select="@until"/></xsl:if>
    <xsl:if test="@issue">: <xsl:value-of select="@issuename"/></xsl:if>
  </xsl:template>


  <!-- a person's face: their picture if you gave one, else their initials; people.js lets you paste one -->
  <xsl:template name="face">
    <xsl:param name="size" select="32"/>
    <span class="face" data-person="{@id}" data-name="{@name}" xmlns="">
      <xsl:choose>
        <xsl:when test="@picture"><img src="/people/{@id}/picture?v={@picture}" alt="" loading="lazy" width="{$size}" height="{$size}"/></xsl:when>
        <xsl:otherwise><span class="initials" aria-hidden="true"><xsl:value-of select="concat(substring(@name, 1, 1), substring(substring-after(@name, ' '), 1, 1))"/></span></xsl:otherwise>
      </xsl:choose>
    </span>
  </xsl:template>

  <xsl:template name="work">
    <xsl:value-of select="@position"/><xsl:if test="@position and @company"> at </xsl:if><xsl:value-of select="@company"/>
  </xsl:template>

  <!-- ── one person ── -->
  <xsl:template match="hub/people">
    <xsl:variable name="id" select="person/@id"/>
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="person/@name"/>
      <xsl:with-param name="body">
        <xsl:apply-templates select="person" mode="golden"/>
        <xsl:if test="possible">
          <section aria-labelledby="possible">
            <h2 id="possible"><xsl:call-template name="icon"><xsl:with-param name="name">user-group</xsl:with-param></xsl:call-template>Could be the same person</h2>
            <ul class="list">
              <xsl:for-each select="possible">
                <li>
                  <div>
                    <a class="name" href="/people/{@id}/"><xsl:value-of select="@name"/></a><p><xsl:call-template name="work"/></p>
                    <xsl:call-template name="verdict"><xsl:with-param name="left" select="@left"/><xsl:with-param name="right" select="@right"/><xsl:with-param name="verdict">same</xsl:with-param><xsl:with-param name="label">Same person</xsl:with-param></xsl:call-template>
                    <xsl:call-template name="verdict"><xsl:with-param name="left" select="@left"/><xsl:with-param name="right" select="@right"/><xsl:with-param name="verdict">different</xsl:with-param><xsl:with-param name="label">Different people</xsl:with-param></xsl:call-template>
                  </div>
                  <p class="side"><xsl:value-of select="@reason"/></p>
                </li>
              </xsl:for-each>
            </ul>
          </section>
        </xsl:if>
        <xsl:for-each select="worked">
          <section aria-labelledby="worked-{position()}">
            <h2 id="worked-{position()}"><xsl:value-of select="."/></h2>
            <p>
              <xsl:choose>
                <xsl:when test="@status = 'now'">Works there now.</xsl:when>
                <xsl:when test="@status = 'before'">Used to work there.</xsl:when>
                <xsl:when test="@status = 'unknown'">Worked there, and perhaps still does.</xsl:when>
                <xsl:when test="@status = 'mentioned'">Mentioned on the card; that is no proof.</xsl:when>
                <xsl:when test="@why">Never worked there.</xsl:when>
                <xsl:otherwise>No sign that they ever worked there.</xsl:otherwise>
              </xsl:choose>
              <xsl:if test="@why"><xsl:text> </xsl:text><span class="source"><xsl:value-of select="@why"/></span></xsl:if>
            </p>
            <xsl:call-template name="worked">
              <xsl:with-param name="id" select="$id"/><xsl:with-param name="company" select="."/>
              <xsl:with-param name="yes" select="not(@status) or @status = 'mentioned'"/>
              <xsl:with-param name="no" select="@status or not(@why)"/>
            </xsl:call-template>
          </section>
        </xsl:for-each>
        <section aria-labelledby="topic">
          <h2 id="topic"><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Make it a topic</h2>
          <xsl:call-template name="make-topic">
            <xsl:with-param name="title" select="concat('Contact ', person/@name)"/>
            <xsl:with-param name="stream">People</xsl:with-param>
            <xsl:with-param name="kind">person</xsl:with-param>
            <xsl:with-param name="ref" select="concat('person:', $id)"/>
            <xsl:with-param name="href" select="person/@url"/>
            <xsl:with-param name="edit" select="true()"/>
          </xsl:call-template>
        </section>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="person" mode="golden">
    <xsl:variable name="id" select="@id"/>
    <article class="person" itemscope="itemscope">
      <xsl:call-template name="itemtype"/>
      <meta itemprop="name" content="{@name}"/>
      <xsl:if test="$hub">
        <div class="portrait" data-person="{@id}" data-name="{@name}">
          <xsl:call-template name="face"><xsl:with-param name="size" select="160"/></xsl:call-template>
          <div class="portrait-help">
            <p>To give <xsl:value-of select="@name"/> a picture, copy one (on LinkedIn: right-click their photo, <em>Copy Image</em>) and press <kbd>⌘V</kbd> here, or drop it on the square.</p>
            <p class="portrait-actions">
              <xsl:if test="@url"><a href="{@url}" rel="noreferrer" target="_blank" data-person="{@id}" data-name="{@name}"><xsl:call-template name="icon"><xsl:with-param name="name">arrow-up-right-from-square</xsl:with-param></xsl:call-template>Open LinkedIn</a></xsl:if>
              <label class="file-button"><xsl:call-template name="icon"><xsl:with-param name="name">image</xsl:with-param></xsl:call-template>Choose a file<input type="file" accept="image/jpeg,image/png,image/webp,image/gif" hidden="hidden"/></label>
              <button type="button" class="quiet remove-picture"><xsl:if test="not(@picture)"><xsl:attribute name="hidden">hidden</xsl:attribute></xsl:if><xsl:call-template name="icon"><xsl:with-param name="name">trash-can</xsl:with-param></xsl:call-template>Remove the picture</button>
            </p>
          </div>
        </div>
      </xsl:if>
      <p class="lead"><xsl:call-template name="work-data"/><xsl:if test="@nickname"> (called <span itemprop="alternateName"><xsl:value-of select="@nickname"/></span>)</xsl:if></p>
      <xsl:if test="issue">
        <ul class="notice"><xsl:for-each select="issue"><li><xsl:value-of select="."/></li></xsl:for-each></ul>
      </xsl:if>
      <section aria-labelledby="reach">
        <h2 id="reach"><xsl:call-template name="icon"><xsl:with-param name="name">address-book</xsl:with-param></xsl:call-template>Contact details</h2>
        <address><dl>
          <xsl:for-each select="phone"><xsl:if test="position() = 1"><dt>Phone</dt></xsl:if><dd><xsl:call-template name="phone"/><xsl:call-template name="origin"/></dd></xsl:for-each>
          <xsl:for-each select="email"><xsl:if test="position() = 1"><dt>Email</dt></xsl:if><dd><xsl:call-template name="email"/><xsl:call-template name="origin"/></dd></xsl:for-each>
          <xsl:for-each select="address"><xsl:if test="position() = 1"><dt>Address</dt></xsl:if><dd><span itemprop="address"><xsl:value-of select="."/></span><xsl:call-template name="origin"/></dd></xsl:for-each>
          <xsl:if test="@url"><dt>LinkedIn</dt><dd><a href="{@url}" itemprop="sameAs" rel="noreferrer"><xsl:value-of select="@url"/></a></dd></xsl:if>
          <xsl:for-each select="link"><xsl:if test="position() = 1"><dt>Links</dt></xsl:if><dd><xsl:choose><xsl:when test="@href"><a href="{@href}" itemprop="url" rel="noreferrer"><xsl:value-of select="."/></a></xsl:when><xsl:otherwise><xsl:value-of select="."/></xsl:otherwise></xsl:choose><xsl:call-template name="origin"/></dd></xsl:for-each>
        </dl></address>
        <xsl:if test="not(phone or email or address or link or @url)"><p>None yet.</p></xsl:if>
      </section>
      <xsl:if test="@birthday or group or note">
        <section aria-labelledby="about">
          <h2 id="about"><xsl:call-template name="icon"><xsl:with-param name="name">file-lines</xsl:with-param></xsl:call-template>About</h2>
          <dl>
            <xsl:if test="@birthday"><dt>Birthday</dt><dd><time itemprop="birthDate" datetime="{@birthday}"><xsl:value-of select="@birthday"/></time></dd></xsl:if>
            <xsl:if test="group"><dt>Groups</dt><dd><xsl:for-each select="group"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="."/></xsl:for-each></dd></xsl:if>
            <xsl:if test="note"><dt>Note</dt><dd class="note-text"><xsl:value-of select="note"/></dd></xsl:if>
          </dl>
        </section>
      </xsl:if>
      <xsl:if test="@connected">
        <section aria-labelledby="relation">
          <h2 id="relation"><xsl:call-template name="icon"><xsl:with-param name="name">users</xsl:with-param></xsl:call-template>You and <xsl:value-of select="@name"/></h2>
          <dl>
            <dt>Connected</dt><dd><time datetime="{@connected}"><xsl:value-of select="@connected"/></time><xsl:if test="activity/@invited">, invited <xsl:value-of select="activity/@invited"/></xsl:if></dd>
            <xsl:for-each select="activity[@last]"><dt>Messages</dt><dd><xsl:value-of select="@sent"/> sent, <xsl:value-of select="@received"/> received, last on <time datetime="{@last}"><xsl:value-of select="@last"/></time></dd></xsl:for-each>
            <xsl:for-each select="activity[@endorsed &gt; 0 or @endorsements &gt; 0]"><dt>Endorsements</dt><dd><xsl:value-of select="@endorsed"/> by you, <xsl:value-of select="@endorsements"/> of you</dd></xsl:for-each>
          </dl>
        </section>
      </xsl:if>
      <section aria-labelledby="records" class="records">
        <h2 id="records"><xsl:call-template name="icon"><xsl:with-param name="name">database</xsl:with-param></xsl:call-template>Source records</h2>
        <div class="scroll"><table>
          <thead><tr><th scope="col">Source</th><th scope="col">Name there</th><th scope="col">Work there</th><th scope="col">Why it belongs here</th></tr></thead>
          <tbody>
            <xsl:for-each select="record">
              <tr>
                <th scope="row"><xsl:value-of select="@source"/></th><td><xsl:value-of select="@name"/></td><td><xsl:call-template name="work"/></td>
                <td>
                  <xsl:choose><xsl:when test="@reason"><xsl:value-of select="@reason"/></xsl:when><xsl:otherwise>The first record</xsl:otherwise></xsl:choose>
                  <xsl:if test="@strength and @key != $id">
                    <div>
                      <xsl:if test="@strength = 'likely'">
                        <xsl:call-template name="verdict"><xsl:with-param name="left" select="$id"/><xsl:with-param name="right" select="@key"/><xsl:with-param name="verdict">same</xsl:with-param><xsl:with-param name="label">Yes, the same person</xsl:with-param></xsl:call-template>
                      </xsl:if>
                      <xsl:call-template name="verdict"><xsl:with-param name="left" select="$id"/><xsl:with-param name="right" select="@key"/><xsl:with-param name="verdict">different</xsl:with-param><xsl:with-param name="label">Not the same person</xsl:with-param></xsl:call-template>
                    </div>
                  </xsl:if>
                </td>
              </tr>
            </xsl:for-each>
          </tbody>
        </table></div>
      </section>
    </article>
  </xsl:template>

  <xsl:template name="itemtype">
    <xsl:attribute name="itemtype">https://schema.org/<xsl:choose><xsl:when test="@kind = 'organisation'">Organization</xsl:when><xsl:otherwise>Person</xsl:otherwise></xsl:choose></xsl:attribute>
  </xsl:template>

  <xsl:template name="work-data">
    <xsl:if test="@position"><span itemprop="jobTitle"><xsl:value-of select="@position"/></span></xsl:if>
    <xsl:if test="@position and @company"> at </xsl:if>
    <xsl:if test="@company and not(@kind = 'organisation')"><span itemprop="worksFor" itemscope="itemscope" itemtype="https://schema.org/Organization"><span itemprop="name"><xsl:value-of select="@company"/></span></span></xsl:if>
  </xsl:template>

  <xsl:template name="phone">
    <a href="tel:{.}" itemprop="telephone"><xsl:value-of select="."/></a>
    <xsl:if test="@doubt = 'country'"><xsl:text> </xsl:text><span class="doubt">written <xsl:value-of select="@written"/>; country worked out</span></xsl:if>
    <xsl:if test="@doubt = 'number'"><xsl:text> </xsl:text><span class="doubt">incomplete, or no country</span></xsl:if>
  </xsl:template>

  <xsl:template name="email">
    <xsl:choose>
      <xsl:when test="@doubt"><xsl:value-of select="."/><xsl:text> </xsl:text><span class="doubt">not well formed</span></xsl:when>
      <xsl:otherwise><a href="mailto:{.}" itemprop="email"><xsl:value-of select="."/></a></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="origin">
    <xsl:text> </xsl:text><span class="source"><xsl:if test="@label"><xsl:value-of select="@label"/>, </xsl:if><xsl:value-of select="@source"/></span>
  </xsl:template>

  <xsl:template name="verdict">
    <xsl:param name="left"/><xsl:param name="right"/><xsl:param name="verdict"/><xsl:param name="label"/>
    <form method="post" action="/people">
      <input type="hidden" name="left" value="{$left}"/>
      <input type="hidden" name="right" value="{$right}"/>
      <input type="hidden" name="verdict" value="{$verdict}"/>
      <button><xsl:value-of select="$label"/></button>
    </form>
  </xsl:template>

  <!-- ── a directory: everyone who fits, on one page; also as a file of its own ── -->
  <xsl:template match="/people">
    <xsl:call-template name="page">
      <xsl:with-param name="title">People<xsl:if test="@worked"> of <xsl:value-of select="@worked"/></xsl:if></xsl:with-param>
      <xsl:with-param name="body">
        <p class="lead"><xsl:value-of select="@found"/> people<xsl:if test="@q">, “<xsl:value-of select="@q"/>”</xsl:if><xsl:call-template name="conditions"/></p>
        <p class="side">Made by singine on <xsl:call-template name="time"><xsl:with-param name="t" select="@made"/></xsl:call-template>. It holds other people's details: keep it to yourself.</p>
        <xsl:apply-templates select="." mode="directory"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="people" mode="directory">
    <xsl:if test="$hub and (@linkedin or @contacts)">
      <nav class="pages side" aria-label="Order">
        <span>Sort by</span>
        <a href="?sort=name"><xsl:if test="@sort = 'name'"><xsl:attribute name="aria-current">true</xsl:attribute></xsl:if>Name</a>
        <a href="?sort=connected"><xsl:if test="@sort = 'connected'"><xsl:attribute name="aria-current">true</xsl:attribute></xsl:if>Latest connection</a>
        <a href="?sort=oldest"><xsl:if test="@sort = 'oldest'"><xsl:attribute name="aria-current">true</xsl:attribute></xsl:if>Earliest connection</a>
      </nav>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="not(@linkedin or @contacts)"><p>No one is here yet. Import your contacts first; <a href="/people/">People</a> tells how.</p></xsl:when>
      <xsl:when test="@worked">
        <nav class="pages" aria-label="On this page">
          <a href="#now">Work there now (<xsl:value-of select="count(person[@worked = 'now'])"/>)</a>
          <a href="#before">Used to (<xsl:value-of select="count(person[@worked = 'before'])"/>)</a>
          <a href="#unknown">Perhaps still there (<xsl:value-of select="count(person[@worked = 'unknown'])"/>)</a>
          <a href="#mentioned">To decide (<xsl:value-of select="count(mentioned/person)"/>)</a>
        </nav>
        <xsl:call-template name="roster"><xsl:with-param name="id">now</xsl:with-param><xsl:with-param name="title">Work there now</xsl:with-param><xsl:with-param name="text">According to their LinkedIn.</xsl:with-param><xsl:with-param name="who" select="person[@worked = 'now']"/></xsl:call-template>
        <xsl:call-template name="roster"><xsl:with-param name="id">before</xsl:with-param><xsl:with-param name="title">Used to work there</xsl:with-param><xsl:with-param name="text">LinkedIn has them elsewhere; an address or a contact card has them at <xsl:value-of select="@worked"/>, or you said so. LinkedIn's export holds no earlier jobs, so some will be missing: add them on their own page.</xsl:with-param><xsl:with-param name="who" select="person[@worked = 'before']"/></xsl:call-template>
        <xsl:call-template name="roster"><xsl:with-param name="id">unknown</xsl:with-param><xsl:with-param name="title">Perhaps still there</xsl:with-param><xsl:with-param name="text">An address or a contact card has them at <xsl:value-of select="@worked"/>, and no LinkedIn record tells where they work now. Shared mailboxes are here too, until you say otherwise.</xsl:with-param><xsl:with-param name="who" select="person[@worked = 'unknown']"/><xsl:with-param name="decide" select="@worked"/></xsl:call-template>
        <xsl:call-template name="roster"><xsl:with-param name="id">mentioned</xsl:with-param><xsl:with-param name="title">To decide</xsl:with-param><xsl:with-param name="text">Their card only mentions <xsl:value-of select="@worked"/>. They count as everyone else until you say they worked there.</xsl:with-param><xsl:with-param name="who" select="mentioned/person"/><xsl:with-param name="decide" select="@worked"/></xsl:call-template>
      </xsl:when>
      <xsl:when test="@sort = 'name'">
        <xsl:variable name="firsts" select="person[generate-id() = generate-id(key('initial', @initial)[1])]"/>
        <nav class="pages letters" aria-label="Letters"><xsl:for-each select="$firsts"><a href="#{@initial}"><xsl:value-of select="@initial"/></a></xsl:for-each></nav>
        <xsl:for-each select="$firsts">
          <xsl:call-template name="roster"><xsl:with-param name="id" select="@initial"/><xsl:with-param name="title" select="@initial"/><xsl:with-param name="who" select="key('initial', @initial)"/></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="@sort = 'connected' or @sort = 'oldest'">
        <xsl:variable name="firsts" select="person[generate-id() = generate-id(key('year', substring(@connected, 1, 4))[1])]"/>
        <nav class="pages letters" aria-label="Years"><xsl:for-each select="$firsts"><a href="#y{substring(@connected, 1, 4)}"><xsl:call-template name="year"/></a></xsl:for-each></nav>
        <xsl:for-each select="$firsts">
          <xsl:call-template name="roster"><xsl:with-param name="id" select="concat('y', substring(@connected, 1, 4))"/><xsl:with-param name="title"><xsl:call-template name="year"/></xsl:with-param><xsl:with-param name="who" select="key('year', substring(@connected, 1, 4))"/></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="roster"><xsl:with-param name="id">all</xsl:with-param><xsl:with-param name="title">Everyone</xsl:with-param><xsl:with-param name="who" select="person"/></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="year">
    <xsl:choose><xsl:when test="@connected"><xsl:value-of select="substring(@connected, 1, 4)"/></xsl:when><xsl:otherwise>Not connected on LinkedIn</xsl:otherwise></xsl:choose>
  </xsl:template>

  <xsl:template name="roster">
    <xsl:param name="id"/><xsl:param name="title"/><xsl:param name="text"/><xsl:param name="who"/><xsl:param name="decide"/>
    <section class="roster" aria-labelledby="{$id}">
      <h2 id="{$id}"><xsl:value-of select="$title"/><xsl:text> </xsl:text><span class="source"><xsl:value-of select="count($who)"/></span></h2>
      <xsl:if test="string($text)"><p class="side"><xsl:value-of select="$text"/></p></xsl:if>
      <xsl:if test="$who">
        <table>
          <thead><tr><th scope="col">Name</th><th scope="col">Connected</th><th scope="col">Work</th><th scope="col">Phone</th><th scope="col">Email</th></tr></thead>
          <tbody>
            <xsl:for-each select="$who">
              <tr itemscope="itemscope">
                <xsl:call-template name="itemtype"/>
                <th scope="row">
                  <xsl:choose>
                    <xsl:when test="$hub"><xsl:call-template name="face"/><a href="/people/{@id}/" itemprop="name"><xsl:value-of select="@name"/></a></xsl:when>
                    <xsl:otherwise><span itemprop="name"><xsl:value-of select="@name"/></span></xsl:otherwise>
                  </xsl:choose>
                  <xsl:if test="@url"><xsl:text> </xsl:text><a class="source" href="{@url}" itemprop="sameAs" rel="noreferrer" target="_blank" data-person="{@id}" data-name="{@name}" aria-label="{@name} on LinkedIn">in</a></xsl:if>
                </th>
                <td class="connected"><xsl:if test="@connected"><time datetime="{@connected}"><xsl:value-of select="@connected"/></time></xsl:if></td>
                <td>
                  <xsl:call-template name="work-data"/>
                  <xsl:if test="$decide">
                    <xsl:text> </xsl:text><span class="source"><xsl:value-of select="@why"/></span>
                    <xsl:if test="$hub"><xsl:call-template name="worked"><xsl:with-param name="id" select="@id"/><xsl:with-param name="company" select="$decide"/><xsl:with-param name="yes" select="@worked = 'mentioned'"/><xsl:with-param name="back" select="concat($hub/nav//entry[@current = 'yes']/@href, '?sort=', $hub/people/@sort)"/></xsl:call-template></xsl:if>
                  </xsl:if>
                </td>
                <td><xsl:for-each select="phone"><div><a href="tel:{.}" itemprop="telephone"><xsl:value-of select="."/></a><xsl:if test="@doubt"><xsl:text> </xsl:text><abbr class="doubt" title="Incomplete, or its country was worked out">?</abbr></xsl:if></div></xsl:for-each></td>
                <td><xsl:for-each select="email"><div><xsl:choose><xsl:when test="@doubt"><xsl:value-of select="."/><xsl:text> </xsl:text><abbr class="doubt" title="Not well formed">?</abbr></xsl:when><xsl:otherwise><a href="mailto:{.}" itemprop="email"><xsl:value-of select="."/></a></xsl:otherwise></xsl:choose></div></xsl:for-each></td>
              </tr>
            </xsl:for-each>
          </tbody>
        </table>
      </xsl:if>
    </section>
  </xsl:template>

  <!-- did they ever work there? -->
  <xsl:template name="worked">
    <xsl:param name="id"/><xsl:param name="company"/><xsl:param name="back"/><xsl:param name="yes" select="true()"/><xsl:param name="no" select="true()"/>
    <form method="post" action="/people">
      <input type="hidden" name="id" value="{$id}"/>
      <input type="hidden" name="company" value="{$company}"/>
      <xsl:if test="$back"><input type="hidden" name="back" value="{$back}"/></xsl:if>
      <xsl:if test="$yes"><button name="verdict" value="yes">Worked there</button></xsl:if>
      <xsl:if test="$no"><button name="verdict" value="no">Never did</button></xsl:if>
    </form>
  </xsl:template>

  <!-- ── the dataset ── -->
  <xsl:template match="dataset" mode="list">
    <dl class="facts">
      <div><dt>people</dt><dd><xsl:value-of select="@people"/></dd></div>
      <xsl:for-each select="source"><div><dt>records from <xsl:value-of select="."/></dt><dd><xsl:value-of select="@records"/></dd></div></xsl:for-each>
      <div><dt>in both</dt><dd><xsl:value-of select="@both"/></dd></div>
    </dl>
    <xsl:for-each select="source[@at]"><p class="side"><xsl:value-of select="."/> imported <xsl:call-template name="time"><xsl:with-param name="t" select="@at"/></xsl:call-template></p></xsl:for-each>
    <xsl:if test="issue">
      <section aria-labelledby="look">
        <h2 id="look"><xsl:call-template name="icon"><xsl:with-param name="name">hourglass-half</xsl:with-param></xsl:call-template>To look at</h2>
        <ul><xsl:for-each select="issue"><li><a href="/people/?issue={@code}"><xsl:value-of select="."/></a>: <xsl:value-of select="@n"/></li></xsl:for-each></ul>
      </section>
    </xsl:if>
    <section aria-labelledby="complete">
      <h2 id="complete"><xsl:call-template name="icon"><xsl:with-param name="name">circle-check</xsl:with-param></xsl:call-template>How complete it is</h2>
      <div class="scroll"><table>
        <thead><tr><th scope="col">Detail</th><th scope="col" class="number">People</th><th scope="col" class="number">Share</th><th scope="col"><span class="source">of everyone</span></th></tr></thead>
        <tbody><xsl:for-each select="field"><tr><th scope="row"><xsl:value-of select="."/></th><td class="number"><xsl:value-of select="@n"/></td><td class="number"><xsl:value-of select="@percent"/>%</td><td><meter min="0" max="100" value="{@percent}"><xsl:value-of select="@percent"/>%</meter></td></tr></xsl:for-each></tbody>
      </table></div>
    </section>
    <xsl:if test="joined">
      <section aria-labelledby="joined">
        <h2 id="joined"><xsl:call-template name="icon"><xsl:with-param name="name">user-group</xsl:with-param></xsl:call-template>What joined the records</h2>
        <div class="scroll"><table>
          <thead><tr><th scope="col">Reason</th><th scope="col">Strength</th><th scope="col" class="number">Records</th></tr></thead>
          <tbody><xsl:for-each select="joined"><tr><th scope="row"><xsl:value-of select="."/></th><td><xsl:value-of select="@strength"/></td><td class="number"><xsl:value-of select="@n"/></td></tr></xsl:for-each></tbody>
        </table></div>
      </section>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
