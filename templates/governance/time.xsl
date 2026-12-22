<?xml version="1.0" encoding="UTF-8"?>
<!-- time.xsl: the circle of the year, and its seasons, weeks and days, from what
     `singine calendar xml` answers. Included by governance.xsl.

     The circle needs no trigonometry. An arc is a whole circle whose pathLength is
     the number of days in the year, so a dash of 90 is a season of 90 days; anything
     else is drawn at twelve o'clock and turned. singine gives every entity its place
     as @from, in days since Nowruz. -->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:svg="http://www.w3.org/2000/svg" xmlns="http://www.w3.org/2000/svg" exclude-result-prefixes="svg">

  <!-- ── pages ── -->
  <xsl:template match="hub/time">
    <xsl:call-template name="page">
      <xsl:with-param name="title">
        <xsl:choose>
          <xsl:when test="year">Year <xsl:value-of select="year/@id"/></xsl:when>
          <xsl:when test="season"><xsl:value-of select="concat(season/@name, ' ', season/@year)"/></xsl:when>
          <xsl:when test="week">Week <xsl:value-of select="concat(week/@n, ' of ', week/@year)"/></xsl:when>
          <xsl:when test="plan">Plan for <xsl:value-of select="concat(plan/@weekday, ' ', plan/@g, ' ', plan/@gmonth, ', ', plan/@jfa, ' ', plan/@jmonthfa)"/></xsl:when>
          <xsl:when test="cycles">Cycles</xsl:when>
          <xsl:when test="occasions">Occasions</xsl:when>
          <xsl:when test="birthdays">Birthdays</xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(date/day/@weekday, ', ', date/@gregorian)"/></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
      <xsl:with-param name="body"><xsl:apply-templates select="." mode="list"/></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="time" mode="list">
    <xsl:choose>
      <xsl:when test="year">
        <div class="circle" xmlns="">
          <div>
            <xsl:apply-templates select="year" mode="wheel"/>
          </div>
          <div>
            <xsl:if test="not(year/@today)"><xsl:apply-templates select="year" mode="facts"/></xsl:if>
            <xsl:apply-templates select="ahead"/>
            <h2><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Put a topic on a date</h2>
            <xsl:call-template name="put"/>
            <form method="get" action="/time/day/"><label for="go">Open a day</label><input id="go" name="date" required="required" placeholder="1405-10-01 or 2026-12-22"/><button>Open</button></form>
          </div>
        </div>
        <xsl:apply-templates select="year" mode="discs"/>
        <xsl:if test="week">
          <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">calendar-week</xsl:with-param></xsl:call-template>This week: <xsl:value-of select="week/@gregorian"/>, <bdi lang="fa"><xsl:value-of select="week/@jalali"/></bdi></h2>
          <xsl:apply-templates select="week" mode="week"/>
        </xsl:if>
        <xsl:apply-templates select="saturday"/>
        <xsl:apply-templates select="changes"/>
        <xsl:apply-templates select="google"/>
      </xsl:when>
      <xsl:when test="plan"><xsl:apply-templates select="plan"/></xsl:when>
      <xsl:when test="season"><xsl:apply-templates select="season" mode="season"/></xsl:when>
      <xsl:when test="week">
        <xsl:apply-templates select="week" mode="dates"/>
        <xsl:apply-templates select="week" mode="week"/>
        <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Put a topic in this week</h2>
        <xsl:call-template name="put"><xsl:with-param name="in" select="week"/></xsl:call-template>
        <xsl:apply-templates select="week" mode="turns"/>
      </xsl:when>
      <xsl:when test="date"><xsl:apply-templates select="date"/></xsl:when>
      <xsl:when test="cycles"><xsl:apply-templates select="cycles"/></xsl:when>
      <xsl:when test="occasions"><xsl:apply-templates select="occasions"/></xsl:when>
      <xsl:when test="birthdays"><xsl:apply-templates select="birthdays"/></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- ── the circle ── -->
  <xsl:template match="year" mode="wheel">
    <xsl:variable name="days" select="@days"/>
    <svg class="wheel" viewBox="-396 -396 792 792" role="group" aria-label="The year {@id} as a circle of weeks">
      <g transform="rotate(-90)">
        <xsl:for-each select="season">
          <circle class="wedge s{@n}" r="103" stroke-width="206" pathLength="{$days}" stroke-dasharray="{@days} {$days - @days}" stroke-dashoffset="{-@from}"/>
          <circle class="track s{@n}" r="214" stroke-width="14" pathLength="{$days}" stroke-dasharray="{@days} {$days - @days}" stroke-dashoffset="{-@from}"/>
        </xsl:for-each>
        <circle class="jalali" r="326" stroke-width="48"/>
        <circle class="gregorian" r="372" stroke-width="38"/>
      </g>
      <circle class="hub" r="96"/>

      <xsl:for-each select="month[@calendar != 'hijri']">
        <xsl:variable name="edge" select="@from * 360 div $days"/>
        <xsl:variable name="mid" select="(@from + @days div 2) * 360 div $days"/>
        <xsl:choose>
          <xsl:when test="@calendar='jalali'">
            <line class="edge" y1="-302" y2="-350" transform="rotate({$edge})"/>
            <g transform="rotate({$mid}) translate(0 -326) rotate({-$mid})">
              <text class="fa" y="6"><xsl:value-of select="@fa"/></text>
            </g>
          </xsl:when>
          <xsl:otherwise>
            <line class="edge" y1="-353" y2="-391" transform="rotate({$edge})"/>
            <xsl:if test="@days &gt; 12">
              <g transform="rotate({$mid}) translate(0 -372) rotate({-$mid})"><text y="5"><xsl:value-of select="substring(@name, 1, 3)"/></text></g>
            </xsl:if>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>

      <xsl:for-each select="week">
        <xsl:variable name="mid" select="(@from + 3.5) * 360 div $days"/>
        <a href="/time/week/{@id}/" class="carriage s{@season} {@tense}">
          <title>Week <xsl:value-of select="@n"/>: <xsl:value-of select="@gregorian"/>, <xsl:value-of select="@jalali"/><xsl:for-each select="topic"><xsl:text>
</xsl:text><xsl:value-of select="."/></xsl:for-each></title>
          <g transform="rotate({$mid})">
            <rect x="-13" y="-270" width="26" height="38" rx="5"/>
            <g transform="translate(0 -251) rotate({-$mid})"><text y="4.5"><xsl:value-of select="@n"/></text></g>
            <xsl:if test="topic">
              <circle class="topics" cy="-286" r="9"/>
              <g transform="translate(0 -286) rotate({-$mid})"><text class="count" y="4"><xsl:value-of select="count(topic)"/></text></g>
            </xsl:if>
          </g>
        </a>
      </xsl:for-each>

      <xsl:for-each select="station">
        <rect class="station" x="-5" y="-5" width="10" height="10" transform="rotate({(@from + .5) * 360 div $days}) translate(0 -214) rotate(45)"><title><xsl:value-of select="concat(@name, ', ', @date)"/></title></rect>
      </xsl:for-each>

      <xsl:for-each select="season">
        <xsl:variable name="mid" select="(@from + @days div 2) * 360 div $days"/>
        <a href="/time/season/{@id}/" class="season {@tense}">
          <g transform="rotate({$mid}) translate(0 -153) rotate({-$mid})">
            <text y="-4"><xsl:value-of select="@name"/></text>
            <text class="fa" y="18"><xsl:value-of select="@persian"/></text>
            <xsl:if test="topic"><text class="small" y="36"><xsl:value-of select="count(topic)"/> topic<xsl:if test="count(topic) &gt; 1">s</xsl:if></text></xsl:if>
          </g>
        </a>
      </xsl:for-each>

      <xsl:choose>
        <xsl:when test="@today">
          <xsl:variable name="now" select="../now"/>
          <xsl:variable name="at" select="(@today + .5) * 360 div $days"/>
          <g class="train" transform="rotate({$at})">
            <title>Today</title>
            <path d="M-20 -223 H2 Q15 -222 17 -206 H-20 Z"/>
            <rect x="-17" y="-219" width="8" height="6" class="window"/>
            <g transform="rotate(-9.2)"><rect x="-13" y="-222" width="25" height="15" rx="3"/></g>
            <g transform="rotate(-17.2)"><rect x="-13" y="-222" width="25" height="15" rx="3"/></g>
          </g>
          <a href="/time/day/{$now/@id}/" class="today">
            <text y="-46" class="small"><xsl:value-of select="$now/@weekday"/></text>
            <text y="-16" class="big"><xsl:value-of select="concat($now/@g, ' ', $now/@gmonth)"/></text>
            <text y="14" class="big fa"><xsl:value-of select="concat($now/@jfa, ' ', $now/@jmonthfa)"/></text>
            <text y="40" class="small"><xsl:value-of select="concat($now/season/@name, ', day ', $now/season/@day)"/></text>
            <text y="57" class="small">of <xsl:value-of select="$now/season/@days"/></text>
          </a>
        </xsl:when>
        <xsl:otherwise><text y="-2" class="big"><xsl:value-of select="@id"/></text><text y="28" class="big fa"><xsl:value-of select="@persian"/></text></xsl:otherwise>
      </xsl:choose>
    </svg>
    <p class="side" xmlns="">Outer ring: Gregorian months. Inner ring: Jalali months. A red number counts the topics on dates in that week; a diamond is a fixed day, such as Nowruz or Yalda night.</p>
    <p class="pages" xmlns=""><a href="/time/year/{@before}/">Previous turn, <xsl:value-of select="@before"/></a><a href="/time/year/{@after}/">Next turn, <xsl:value-of select="@after"/></a><xsl:if test="not(@today)"><a href="/time/">Today</a></xsl:if></p>
  </xsl:template>

  <xsl:template match="year" mode="facts">
    <dl xmlns=""><dt>Gregorian</dt><dd><xsl:value-of select="@gregorian"/></dd><dt>Jalali</dt><dd lang="fa" dir="rtl"><xsl:value-of select="@jalali"/></dd><dt>Days</dt><dd><xsl:value-of select="@days"/></dd></dl>
  </xsl:template>

  <!-- ── a day's work blocks, with a topic in each ── -->
  <xsl:template match="saturday">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">calendar-days</xsl:with-param></xsl:call-template>Saturday <xsl:value-of select="concat(@g, ' ', @gmonth)"/>, <bdi lang="fa"><xsl:value-of select="concat(@jfa, ' ', @jmonthfa)"/></bdi></h2>
    <p xmlns="">
      <xsl:choose>
        <xsl:when test="@accepted='yes'">The plan is accepted. <a href="/time/plan/{@first}/">Change it</a></xsl:when>
        <xsl:otherwise>There is no plan yet. <a href="/time/plan/{@first}/">See what singine proposes</a></xsl:otherwise>
      </xsl:choose>
    </p>
  </xsl:template>

  <xsl:template match="plan">
    <xsl:choose>
      <xsl:when test="block">
        <p xmlns=""><xsl:choose>
          <xsl:when test="@accepted='yes'">You accepted this plan. Change a block and accept it again to replace it.</xsl:when>
          <xsl:otherwise>This is a proposal. Nothing is kept or written to Google Calendar until you accept it.</xsl:otherwise>
        </xsl:choose></p>
        <form method="post" action="/time" class="plan" xmlns="">
          <input type="hidden" name="plan" value="{@first}"/>
          <xsl:for-each select="block">
            <xsl:variable name="topic" select="@topic"/>
            <p>
              <label for="block-{position()}"><strong><xsl:value-of select="@stream"/></strong><xsl:text> </xsl:text><xsl:value-of select="@name"/>
                <span class="side"><xsl:for-each select="part"><xsl:if test="position() &gt; 1">,</xsl:if><xsl:text> </xsl:text><xsl:value-of select="concat(@start, ' to ', @end)"/></xsl:for-each></span></label>
              <select id="block-{position()}" name="block-{@id}">
                <option value="">No topic</option>
                <xsl:if test="@topic != '' and not($hub/time/choose/option[@id=$topic])"><option value="{@topic}" selected="selected"><xsl:value-of select="@title"/></option></xsl:if>
                <xsl:for-each select="$hub/time/choose/option"><option value="{@id}"><xsl:if test="@id=$topic"><xsl:attribute name="selected">selected</xsl:attribute></xsl:if><xsl:value-of select="."/></option></xsl:for-each>
              </select>
              <xsl:if test="@why != ''"><span class="side"> Proposed because: <xsl:value-of select="@why"/></span></xsl:if>
            </p>
          </xsl:for-each>
          <button><xsl:call-template name="icon"><xsl:with-param name="name">circle-check</xsl:with-param></xsl:call-template>Accept this plan</button>
        </form>
      </xsl:when>
      <xsl:otherwise><p xmlns="">There are no work blocks on this day.</p></xsl:otherwise>
    </xsl:choose>
    <p class="pages" xmlns=""><a href="/time/day/{@first}/">See the whole day</a><a href="/time/">Time</a></p>
  </xsl:template>

  <xsl:template match="changes">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">pen-to-square</xsl:with-param></xsl:call-template>Last changes</h2>
    <ul class="changes" xmlns="">
      <xsl:for-each select="change">
        <li><span class="side"><xsl:value-of select="@at"/></span><xsl:text> </xsl:text><xsl:value-of select="."/><xsl:text> </xsl:text>
          <xsl:choose>
            <xsl:when test="@undone"><span class="side">undone <xsl:value-of select="@undone"/></span></xsl:when>
            <xsl:otherwise><form method="post" action="/time"><input type="hidden" name="undo" value="{@id}"/><button aria-label="Undo: {.}">Undo</button></form></xsl:otherwise>
          </xsl:choose>
          <xsl:if test="@waiting"><span class="side"> · waiting for Google Calendar</span></xsl:if></li>
      </xsl:for-each>
    </ul>
  </xsl:template>

  <xsl:template match="google">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">calendar-days</xsl:with-param></xsl:call-template>Google Calendar</h2>
    <p xmlns="">
      <xsl:value-of select="@calendar"/>
      <xsl:if test="@read">, read <xsl:value-of select="@read"/></xsl:if>
      <xsl:if test="@written">, <xsl:value-of select="@events"/> topic events written <xsl:value-of select="@written"/></xsl:if>
      <xsl:text>.</xsl:text>
      <xsl:if test="@writes='no'"> Singine only reads it; to let it write topics’ dates: <code>singine calendar sign-in</code></xsl:if>
      <xsl:if test="@writes='yes' and not(@written)"> Nothing is written yet; to begin: <code>singine calendar sync</code></xsl:if>
    </p>
    <xsl:if test="text()"><p xmlns=""><strong>It went wrong the last time: </strong><xsl:value-of select="."/></p></xsl:if>
  </xsl:template>

  <xsl:template match="ahead">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">hourglass-half</xsl:with-param></xsl:call-template>Next stops</h2>
    <ol class="stops" xmlns="">
      <xsl:for-each select="stop">
        <li class="{name(*)}">
          <a class="when" href="/time/day/{@id}/"><time datetime="{@first}"><xsl:value-of select="concat(@g, ' ', @gmonth)"/></time><span lang="fa" dir="rtl"><xsl:value-of select="concat(@jfa, ' ', @jmonthfa)"/></span></a>
          <span>
            <xsl:choose>
              <xsl:when test="season"><a href="/time/season/{season/@id}/"><xsl:value-of select="season/@name"/> begins</a></xsl:when>
              <xsl:when test="topic"><xsl:apply-templates select="topic" mode="name"/></xsl:when>
              <xsl:when test="station"><xsl:value-of select="station/@name"/></xsl:when>
              <xsl:otherwise><xsl:if test="event/@stream != 'Other'"><xsl:value-of select="event/@stream"/><xsl:if test="event != ''">: </xsl:if></xsl:if><xsl:value-of select="event"/></xsl:otherwise>
            </xsl:choose>
            <span class="side"><xsl:choose><xsl:when test="@in = 0">today</xsl:when><xsl:when test="@in = 1">tomorrow</xsl:when><xsl:otherwise>in <xsl:value-of select="@in"/> days</xsl:otherwise></xsl:choose></span>
          </span>
        </li>
      </xsl:for-each>
    </ol>
  </xsl:template>

  <!-- ── a topic on a date ── -->
  <xsl:template match="topic" mode="name">
    <xsl:if test="@start"><span class="side" xmlns=""><xsl:value-of select="@start"/><xsl:text> </xsl:text></span></xsl:if>
    <a href="/topics/{@id}/" xmlns=""><xsl:if test="@status='Done'"><xsl:attribute name="class">finished</xsl:attribute></xsl:if><xsl:value-of select="."/></a>
    <xsl:choose>
      <xsl:when test="@when='due'"><span class="side" xmlns=""> comes back</span></xsl:when>
      <xsl:when test="@repeat"><span class="side" xmlns=""><xsl:text> </xsl:text><xsl:value-of select="@repeat"/></span></xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="topics-here">
    <xsl:param name="topics" select="topic"/>
    <xsl:if test="$topics">
      <ul class="here" xmlns="">
        <xsl:for-each select="$topics">
          <li><xsl:apply-templates select="." mode="name"/>
            <xsl:if test="@when != 'due'">
              <form method="post" action="/time"><input type="hidden" name="topic" value="{@id}"/><input type="hidden" name="remove" value="{@when}"/><input type="hidden" name="back" value="/time/{@kind}/{@date}/"/><button aria-label="Take {.} off this date" title="Take it off this date">×</button></form>
            </xsl:if>
          </li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

  <xsl:template name="repeats">
    <label xmlns="">Comes back <select name="repeat"><option value="">Never: once</option><option value="weekly">Every week</option><option value="yearly-jalali">Every year, by the Jalali date</option><option value="yearly-gregorian">Every year, by the Gregorian date</option></select></label>
  </xsl:template>

  <xsl:template name="put">
    <xsl:param name="in" select="/.."/>
    <xsl:param name="topic"/>
    <xsl:variable name="choose" select="$hub/time/choose/option"/>
    <xsl:choose>
      <xsl:when test="not($topic) and not($choose)"><p xmlns="">There is no open topic to put on a date. Make one from <a href="/sources/">Sources</a>.</p></xsl:when>
      <xsl:otherwise>
        <form method="post" action="/time" class="put" xmlns="">
          <xsl:choose>
            <xsl:when test="$topic"><input type="hidden" name="topic" value="{$topic}"/></xsl:when>
            <xsl:otherwise><label>Topic <select name="topic"><xsl:for-each select="$choose"><option value="{@id}"><xsl:value-of select="."/></option></xsl:for-each></select></label></xsl:otherwise>
          </xsl:choose>
          <xsl:choose>
            <xsl:when test="$in">
              <label>On <select name="on">
                <xsl:for-each select="$in/day"><option value="day {@id}"><xsl:if test="@tense='now' and count($in/day) &gt; 1"><xsl:attribute name="selected">selected</xsl:attribute></xsl:if><xsl:value-of select="concat(@weekday, ' ', @g, ' ', @gmonth, ', ', @jfa, ' ', @jmonthfa)"/></option></xsl:for-each>
                <xsl:for-each select="$in/descendant-or-self::week[1]"><option value="week {@id}">The whole week</option></xsl:for-each>
                <xsl:for-each select="$in/descendant-or-self::season[1]"><option value="season {@first}">All of <xsl:value-of select="concat(@name, ' ', @year)"/></option></xsl:for-each>
              </select></label>
            </xsl:when>
            <xsl:otherwise>
              <label>Date <input name="date" required="required" placeholder="1405-10-01 or 2026-12-22"/></label>
              <label>On <select name="kind"><option value="day">That day</option><option value="week">Its whole week</option><option value="season">Its whole season</option></select></label>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="repeats"/>
          <button><xsl:call-template name="icon"><xsl:with-param name="name">calendar-days</xsl:with-param></xsl:call-template>Put it there</button>
        </form>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- on a topic's own page -->
  <xsl:template name="topic-dates">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">calendar-days</xsl:with-param></xsl:call-template>Dates</h2>
    <xsl:if test="when">
      <ul class="here" xmlns="">
        <xsl:for-each select="when">
          <li><a href="/time/{@kind}/{@date}/"><xsl:value-of select="."/></a>
            <form method="post" action="/time"><input type="hidden" name="topic" value="{../@id}"/><input type="hidden" name="remove" value="{@id}"/><input type="hidden" name="back" value="/topics/{../@id}/"/><button title="Take it off this date" aria-label="Take it off {.}">×</button></form></li>
        </xsl:for-each>
      </ul>
    </xsl:if>
    <xsl:if test="@status='To do' or @status='Active'"><xsl:call-template name="put"><xsl:with-param name="topic" select="@id"/></xsl:call-template></xsl:if>
  </xsl:template>

  <!-- ── a week ── -->
  <xsl:template match="week | date" mode="dates">
    <p class="lead" xmlns=""><xsl:value-of select="@gregorian"/> · <span lang="fa" dir="rtl"><xsl:value-of select="@jalali"/></span></p>
    <p class="pages" xmlns="">
      <a href="/time/{@kind}/{before/@id}/">Previous <xsl:value-of select="@kind"/></a>
      <a href="/time/{@kind}/{after/@id}/">Next <xsl:value-of select="@kind"/></a>
      <xsl:if test="self::date"><a href="/time/week/{week/@id}/">Week <xsl:value-of select="week/@n"/></a></xsl:if>
      <a href="/time/season/{season/@id}/"><xsl:value-of select="concat(season/@name, ' ', season/@year)"/></a>
      <xsl:if test="@iso"><span>ISO week <xsl:value-of select="@iso"/></span></xsl:if>
    </p>
  </xsl:template>

  <xsl:template match="week | date" mode="week">
    <xsl:variable name="opens" select="@opens * 60"/>
    <xsl:variable name="height" select="(@closes - @opens) * 60"/>
    <xsl:if test="topic"><p class="whole" xmlns=""><strong>All week</strong></p><xsl:call-template name="topics-here"/></xsl:if>
    <div class="scroll" xmlns="">
      <table class="week days-{count(day)}">
        <thead><tr><th class="gutter"><span class="away">Hours</span></th>
          <xsl:for-each select="day"><th scope="col" class="{@tense} s{substring-after(@season, '-')}">
            <a href="/time/day/{@id}/"><span><xsl:value-of select="@weekday"/><xsl:if test="@tense='now'"> · today</xsl:if></span>
              <span class="dates"><time datetime="{@first}"><b><xsl:value-of select="@g"/></b><xsl:text> </xsl:text><xsl:value-of select="@gmonth"/></time><span lang="fa" dir="rtl"><b><xsl:value-of select="@jfa"/></b><xsl:text> </xsl:text><xsl:value-of select="@jmonthfa"/></span></span></a>
          </th></xsl:for-each></tr></thead>
        <tbody>
          <xsl:if test="day[station or topic or event[@allday]]">
            <tr class="notes"><th class="gutter"></th><xsl:for-each select="day"><td>
              <xsl:for-each select="station"><p class="stop"><xsl:value-of select="@name"/><xsl:if test="@fa != ''"><xsl:text> </xsl:text><span lang="fa"><xsl:value-of select="@fa"/></span></xsl:if></p></xsl:for-each>
              <xsl:for-each select="event[@allday]"><p><xsl:call-template name="event-name"/></p></xsl:for-each>
              <xsl:call-template name="topics-here"/>
            </td></xsl:for-each></tr>
          </xsl:if>
          <xsl:if test="@opens">
            <tr><th class="gutter"><svg width="100%" height="{$height}" aria-hidden="true" xmlns="http://www.w3.org/2000/svg"><xsl:call-template name="hour"><xsl:with-param name="h" select="@opens"/><xsl:with-param name="end" select="@closes"/><xsl:with-param name="opens" select="@opens"/><xsl:with-param name="text" select="true()"/></xsl:call-template></svg></th>
            <xsl:for-each select="day"><td>
              <svg class="hours {@tense}" width="100%" height="{$height}" xmlns="http://www.w3.org/2000/svg">
                <xsl:call-template name="hour"><xsl:with-param name="h" select="../@opens"/><xsl:with-param name="end" select="../@closes"/><xsl:with-param name="opens" select="../@opens"/></xsl:call-template>
                <xsl:for-each select="event[@minutes]">
                  <svg x="{100 * @lane div @lanes}%" y="{@from - $opens}" width="{100 div @lanes}%" height="{@minutes}">
                    <xsl:attribute name="class">event c<xsl:value-of select="@slot"/><xsl:if test="@free"> free</xsl:if></xsl:attribute>
                    <title><xsl:value-of select="concat(@start, ' to ', @end, ', ', @stream)"/><xsl:if test=". != ''">: <xsl:value-of select="."/></xsl:if></title>
                    <rect class="fill" y="1" width="100%" height="{@minutes - 2}" rx="3"/><rect class="bar" y="1" width="4" height="{@minutes - 2}"/>
                    <foreignObject width="100%" height="{@minutes}"><div xmlns=""><xsl:if test="@minutes &lt; 45"><xsl:attribute name="class">short</xsl:attribute></xsl:if><xsl:call-template name="event-name"/></div></foreignObject>
                  </svg>
                </xsl:for-each>
                <xsl:if test="@tense='now' and ../@clock &gt; $opens and ../@clock &lt; ../@closes * 60"><line class="clock" x2="100%" y1="{../@clock - $opens}" y2="{../@clock - $opens}"/></xsl:if>
              </svg>
            </td></xsl:for-each></tr>
          </xsl:if>
        </tbody>
      </table>
    </div>
    <xsl:if test="not(@opens)"><p xmlns="">Nothing from your calendar here. Read it in with <code>singine calendar import FILE.ics</code>.</p></xsl:if>
    <xsl:if test="stream">
      <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">clock</xsl:with-param></xsl:call-template>Planned hours</h2>
      <xsl:variable name="most"><xsl:for-each select="stream"><xsl:sort select="@minutes" data-type="number" order="descending"/><xsl:if test="position()=1"><xsl:value-of select="@minutes"/></xsl:if></xsl:for-each></xsl:variable>
      <table class="streams" xmlns=""><tbody>
        <xsl:for-each select="stream"><xsl:sort select="@minutes" data-type="number" order="descending"/>
          <tr><th scope="row"><xsl:value-of select="@name"/></th><td class="number"><xsl:value-of select="@hours"/></td><td><svg width="100%" height="12" aria-hidden="true" xmlns="http://www.w3.org/2000/svg"><rect class="bar c{@slot}" width="{100 * @minutes div $most}%" height="12" rx="3"/></svg></td></tr>
        </xsl:for-each>
      </tbody></table>
    </xsl:if>
  </xsl:template>

  <xsl:template name="event-name">
    <xsl:if test="@stream != 'Other'"><strong xmlns=""><xsl:value-of select="@stream"/></strong><xsl:text> </xsl:text></xsl:if><xsl:value-of select="."/>
  </xsl:template>

  <xsl:template name="hour">
    <xsl:param name="h"/><xsl:param name="end"/><xsl:param name="opens"/><xsl:param name="text" select="false()"/>
    <xsl:if test="$h &lt; $end">
      <xsl:choose>
        <xsl:when test="$text"><text x="100%" y="{($h - $opens) * 60 + 12}"><xsl:value-of select="$h"/>:00</text></xsl:when>
        <xsl:otherwise><line class="line" x2="100%" y1="{($h - $opens) * 60 + .5}" y2="{($h - $opens) * 60 + .5}"/></xsl:otherwise>
      </xsl:choose>
      <xsl:call-template name="hour"><xsl:with-param name="h" select="$h + 1"/><xsl:with-param name="end" select="$end"/><xsl:with-param name="opens" select="$opens"/><xsl:with-param name="text" select="$text"/></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- the same place on the circle, one turn away -->
  <xsl:template match="week | season | date" mode="turns">
    <h2 xmlns="">The same <xsl:choose><xsl:when test="self::date">day</xsl:when><xsl:otherwise><xsl:value-of select="name()"/></xsl:otherwise></xsl:choose> on other turns</h2>
    <dl class="turns" xmlns="">
      <xsl:for-each select="turn">
        <dt><a href="/time/{@kind}/{@id}/"><xsl:choose>
          <xsl:when test="@kind='season'"><xsl:value-of select="concat(@name, ' ', @year)"/></xsl:when>
          <xsl:when test="@kind='week'">Week <xsl:value-of select="concat(@n, ' of ', @year)"/></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(@weekday, ' ', @gregorian)"/></xsl:otherwise>
        </xsl:choose></a></dt>
        <dd>
          <span class="side"><xsl:choose>
            <xsl:when test="@same='jalali'">Same Jalali date, <bdi lang="fa"><xsl:value-of select="@jalali"/></bdi></xsl:when>
            <xsl:when test="@same='gregorian'">Same Gregorian date, <bdi lang="fa"><xsl:value-of select="@jalali"/></bdi></xsl:when>
            <xsl:when test="@same">Same date in both calendars, <bdi lang="fa"><xsl:value-of select="@jalali"/></bdi></xsl:when>
            <xsl:otherwise><xsl:value-of select="@gregorian"/></xsl:otherwise>
          </xsl:choose></span>
          <xsl:if test="topic"><ul class="here"><xsl:for-each select="topic"><li><xsl:apply-templates select="." mode="name"/></li></xsl:for-each></ul></xsl:if>
          <xsl:if test="not(topic)"><span class="side">. No topics.</span></xsl:if>
        </dd>
      </xsl:for-each>
    </dl>
  </xsl:template>

  <!-- ── a day ── -->
  <xsl:template match="date">
    <xsl:apply-templates select="." mode="dates"/>
    <xsl:apply-templates select="." mode="week"/>
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Put a topic on this day</h2>
    <xsl:call-template name="put"><xsl:with-param name="in" select="."/></xsl:call-template>
    <xsl:apply-templates select="." mode="turns"/>
  </xsl:template>

  <!-- ── a season: thirteen weeks, a row each ── -->
  <xsl:template match="season" mode="season">
    <p class="lead" xmlns=""><xsl:value-of select="@gregorian"/> · <span lang="fa" dir="rtl"><xsl:value-of select="concat(@persian, '، ', @fa)"/></span></p>
    <p class="pages" xmlns="">
      <xsl:for-each select="before | after"><a href="/time/season/{@id}/"><xsl:value-of select="concat(@name, ' ', @year)"/></a></xsl:for-each>
      <xsl:if test="@day"><span>Day <xsl:value-of select="@day"/> of <xsl:value-of select="@days"/></span></xsl:if>
    </p>
    <xsl:if test="topic"><p class="whole" xmlns=""><strong>All season</strong></p><xsl:call-template name="topics-here"/></xsl:if>
    <div class="scroll" xmlns=""><table class="season-weeks s{@n}">
      <thead><tr><th scope="col">Week</th><xsl:for-each select="week[1]/day"><th scope="col"><xsl:value-of select="@weekday"/><xsl:text> </xsl:text><span lang="fa"><xsl:value-of select="@weekdayfa"/></span></th></xsl:for-each></tr></thead>
      <tbody><xsl:for-each select="week">
        <tr class="{@tense}"><th scope="row"><a href="/time/week/{@id}/"><xsl:value-of select="@n"/></a><xsl:call-template name="topics-here"/></th>
          <xsl:for-each select="day">
            <td><xsl:attribute name="class"><xsl:value-of select="@tense"/><xsl:if test="@outside"> outside</xsl:if></xsl:attribute>
              <a class="dates" href="/time/day/{@id}/"><time datetime="{@first}"><xsl:if test="@g = 1"><xsl:attribute name="class">new</xsl:attribute></xsl:if><xsl:value-of select="@g"/><xsl:if test="@g = 1 or (position()=1 and not(../preceding-sibling::week))"><xsl:text> </xsl:text><xsl:value-of select="@gmonth"/></xsl:if></time>
                <span lang="fa" dir="rtl"><xsl:if test="@j = 1"><xsl:attribute name="class">new</xsl:attribute></xsl:if><xsl:value-of select="@jfa"/><xsl:if test="@j = 1 or (position()=1 and not(../preceding-sibling::week))"><xsl:text> </xsl:text><xsl:value-of select="@jmonthfa"/></xsl:if></span></a>
              <xsl:for-each select="station"><p class="stop"><xsl:value-of select="@name"/></p></xsl:for-each>
              <xsl:for-each select="event"><p><xsl:if test="not(@allday)"><xsl:value-of select="@start"/><xsl:text> </xsl:text></xsl:if><xsl:call-template name="event-name"/></p></xsl:for-each>
              <xsl:call-template name="topics-here"/>
            </td>
          </xsl:for-each></tr>
      </xsl:for-each></tbody>
    </table></div>
    <p class="side" xmlns="">Weekly routines are left out here; they are on each week's page.</p>
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Put a topic in this season</h2>
    <xsl:choose>
      <xsl:when test="$hub/time/choose/option">
        <form method="post" action="/time" class="put" xmlns=""><input type="hidden" name="on" value="season {@first}"/>
          <label>Topic <select name="topic"><xsl:for-each select="$hub/time/choose/option"><option value="{@id}"><xsl:value-of select="."/></option></xsl:for-each></select></label>
          <label>Comes back <select name="repeat"><option value="">Never: once</option><option value="yearly-jalali">Every <xsl:value-of select="@name"/></option></select></label>
          <button><xsl:call-template name="icon"><xsl:with-param name="name">calendar-days</xsl:with-param></xsl:call-template>Put it there</button></form>
      </xsl:when>
      <xsl:otherwise><p xmlns="">There is no open topic.</p></xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="turns"/>
  </xsl:template>

  <!-- ── what comes back ── -->
  <xsl:template match="cycles">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">table-list</xsl:with-param></xsl:call-template>Topics</h2>
    <xsl:choose>
      <xsl:when test="topic"><ul class="here" xmlns=""><xsl:for-each select="topic"><li><a href="/topics/{@id}/"><xsl:value-of select="."/></a><span class="side"><xsl:text> </xsl:text><xsl:value-of select="@often"/><xsl:if test="@due != ''">, back on <a href="/time/day/{@due}/"><xsl:value-of select="@due"/></a></xsl:if></span></li></xsl:for-each></ul></xsl:when>
      <xsl:otherwise><p xmlns="">No topic comes back yet.</p></xsl:otherwise>
    </xsl:choose>
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">arrows-rotate</xsl:with-param></xsl:call-template>Routines</h2>
    <xsl:choose>
      <xsl:when test="event">
        <div class="scroll" xmlns=""><table><thead><tr><th scope="col">Stream</th><th scope="col">What</th><th scope="col">When</th><th scope="col">Time</th></tr></thead><tbody>
          <xsl:for-each select="event"><xsl:sort select="@slot = 0"/><xsl:sort select="@slot" data-type="number"/><xsl:sort select="@stream"/>
            <tr><th scope="row" class="stream"><svg width="12" height="12" aria-hidden="true" xmlns="http://www.w3.org/2000/svg"><rect class="bar c{@slot}" width="12" height="12" rx="3"/></svg><xsl:text> </xsl:text><xsl:value-of select="@stream"/></th><td><xsl:value-of select="."/></td><td><xsl:value-of select="@often"/></td><td><xsl:choose><xsl:when test="@allday">all day</xsl:when><xsl:otherwise><xsl:value-of select="concat(@start, '–', @end)"/></xsl:otherwise></xsl:choose></td></tr>
          </xsl:for-each>
        </tbody></table></div>
        <p class="side" xmlns="">From <xsl:for-each select="source"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="@name"/> (<xsl:value-of select="@events"/> events, read <xsl:value-of select="substring(@taken, 1, 10)"/>)</xsl:for-each>.</p>
      </xsl:when>
      <xsl:otherwise><p xmlns="">No routines yet. Read your calendar in with <code>singine calendar import FILE.ics</code>.</p></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- ── occasions: birthdays, Iran's Jalali days, and the Hijri days that move ──
       Rings from the outside in: Jalali months, birthdays, Iran's Jalali days, this
       turn's Hijri days, then seven turns of the year, three before this one and three
       after, each with Ramadan and the first ten days of Muharram on it. Those arcs step
       back about 11 days a turn: the Hijri year is a spiral on the solar circle. -->
  <xsl:template match="occasions">
    <xsl:variable name="days" select="@days"/>
    <div class="circle" xmlns="">
      <div>
        <svg class="wheel occasions-wheel" viewBox="-400 -400 800 800" role="group" aria-label="The year {@year}: birthdays, Iran's days, and the Hijri days that move back each year" xmlns="http://www.w3.org/2000/svg">
          <g transform="rotate(-90)">
            <circle class="jalali" r="374" stroke-width="44"/>
            <circle class="lane people" r="334" stroke-width="30"/>
            <circle class="lane iran" r="300" stroke-width="30"/>
            <circle class="lane country" r="266" stroke-width="30"/>
            <circle class="lane hijri" r="234" stroke-width="28"/>
            <xsl:for-each select="ring">
              <xsl:variable name="r" select="104 + (position() - 1) * 18"/>
              <xsl:variable name="d" select="@days"/>
              <circle class="year-track" r="{$r}" stroke-width="2"><xsl:if test="@now"><xsl:attribute name="class">year-track now</xsl:attribute></xsl:if></circle>
              <xsl:for-each select="arc">
                <circle class="arc {@kind}" r="{$r}" stroke-width="12" pathLength="{$d}" stroke-dasharray="{@days} {$d - @days}" stroke-dashoffset="{-@from}"><title><xsl:value-of select="concat(@name, ' ', @year, ', from ', @date)"/></title></circle>
              </xsl:for-each>
            </xsl:for-each>
          </g>
          <circle class="hub" r="90"/>

          <xsl:for-each select="month">
            <xsl:variable name="edge" select="@from * 360 div $days"/>
            <xsl:variable name="mid" select="(@from + @days div 2) * 360 div $days"/>
            <line class="edge" y1="-352" y2="-396" transform="rotate({$edge})"/>
            <line class="edge faint" y1="-96" y2="-350" transform="rotate({$edge})"/>
            <g transform="rotate({$mid}) translate(0 -374) rotate({-$mid})"><text class="fa" y="6"><xsl:value-of select="@fa"/></text></g>
          </xsl:for-each>

          <xsl:for-each select="ring">
            <xsl:variable name="r" select="104 + (position() - 1) * 18"/>
            <xsl:for-each select="mark">
              <circle class="mark" r="3.5" transform="rotate({(@from + .5) * 360 div ../@days}) translate(0 {-$r})"><title><xsl:value-of select="concat(@name, ', ', @date)"/></title></circle>
            </xsl:for-each>
            <text class="ring-year" x="-8" y="{-$r + 4}"><xsl:if test="@now"><xsl:attribute name="class">ring-year now</xsl:attribute></xsl:if><xsl:value-of select="@year"/></text>
          </xsl:for-each>

          <xsl:for-each select="dot">
            <xsl:variable name="at" select="(@from + .5) * 360 div $days"/>
            <xsl:choose>
              <xsl:when test="@kind = 'birthday'">
                <g class="dot birthday" transform="rotate({$at}) translate(0 -334)"><title><xsl:value-of select="concat(@name, ', ', @date)"/></title>
                  <circle r="11"/><g transform="rotate({-$at})"><text y="4.5"><xsl:value-of select="substring(@name, 1, 1)"/></text></g></g>
              </xsl:when>
              <xsl:otherwise>
                <rect class="dot {@kind} holiday-{@holiday}" x="-5" y="-5" width="10" height="10" transform="rotate({$at}) translate(0 {-300 + 34 * (@kind = 'country') + 66 * (@kind = 'hijri')}) rotate(45)"><title><xsl:if test="@country != ''"><xsl:value-of select="concat(@country, ': ')"/></xsl:if><xsl:value-of select="concat(@name, ', ', @date)"/><xsl:if test="@holiday = 'yes'"> (holiday)</xsl:if></title></rect>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>

          <line class="needle" y1="-92" y2="-396" transform="rotate({(@today + .5) * 360 div $days})"><title>Today</title></line>
          <xsl:for-each select="now">
            <text y="-38" class="small"><xsl:value-of select="@weekday"/></text>
            <text y="-12" class="big2"><xsl:value-of select="concat(@g, ' ', @gmonth)"/></text>
            <text y="16" class="big2 fa"><xsl:value-of select="concat(@jfa, ' ', @jmonthfa)"/></text>
            <text y="42" class="big2 fa hijri-text"><xsl:value-of select="concat(@hfa, ' ', @hmonthfa)"/></text>
          </xsl:for-each>
        </svg>
        <ul class="legend" xmlns="">
          <li><span class="key birthday"></span>Birthdays, in the calendar each person remembers</li>
          <li><span class="key iran"></span>Iran, by the Jalali calendar: fixed on the circle</li>
          <xsl:for-each select="holidays"><li><span class="key country"></span><xsl:value-of select="@name"/>, from Google's holiday calendar</li></xsl:for-each>
          <li><span class="key hijri"></span>Iran, by the Hijri calendar: about 11 days earlier every year. A filled diamond is a public holiday</li>
          <li><span class="key ramadan"></span><bdi lang="fa">رمضان</bdi> and <span class="key muharram"></span><bdi lang="fa">محرم تا عاشورا</bdi>, on seven turns of the year from <xsl:value-of select="ring[1]/@year"/> (inside) to <xsl:value-of select="ring[last()]/@year"/>: the spiral</li>
        </ul>
      </div>
      <div>
        <xsl:apply-templates select="ahead" mode="soon"/>
        <xsl:apply-templates select="people"/>
        <xsl:if test="holidays">
          <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">flag</xsl:with-param></xsl:call-template>Holidays of other countries</h2>
          <ul class="here" xmlns=""><xsl:for-each select="holidays"><li><xsl:value-of select="@name"/><span class="side"> · read from Google on <xsl:value-of select="@taken"/>, covers <xsl:value-of select="concat(substring(@first, 1, 4), ' to ', substring(@last, 1, 4))"/></span></li></xsl:for-each></ul>
          <p class="side" xmlns="">Read them again with <code>singine calendar holidays refresh</code>.</p>
        </xsl:if>
      </div>
    </div>
    <xsl:apply-templates select="ahead" mode="year"/>
  </xsl:template>

  <!-- what kind of occasion: a birthday, Iran by the Jalali (solar) or the Hijri (lunar) calendar, another country -->
  <xsl:template name="kind-icon">
    <span class="icon k-{@kind} i-{substring-before(substring-after('|birthday:cake-candles|iran:sun|hijri:moon|country:flag|', concat('|', @kind, ':')), '|')}" aria-hidden="true" xmlns=""></span>
  </xsl:template>

  <xsl:template match="ahead" mode="soon">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">hourglass-half</xsl:with-param></xsl:call-template>The next 30 days</h2>
    <ol class="stops" xmlns="">
      <xsl:for-each select="occasion[@in &lt;= 30]">
        <li class="{@kind}">
          <a class="when" href="/time/day/{@date}/"><time datetime="{@date}"><xsl:value-of select="concat(@g, ' ', @gmonth)"/></time><bdi lang="fa"><xsl:value-of select="concat(@jfa, ' ', @jmonthfa)"/></bdi></a>
          <span><xsl:call-template name="kind-icon"/><xsl:if test="@country"><xsl:value-of select="concat(@country, ': ')"/></xsl:if><xsl:value-of select="@name"/><xsl:if test="@holiday = 'yes'"><span class="holiday"> holiday</span></xsl:if>
            <span class="side"><xsl:choose><xsl:when test="@in = 0">today</xsl:when><xsl:when test="@in = 1">tomorrow</xsl:when><xsl:otherwise>in <xsl:value-of select="@in"/> days</xsl:otherwise></xsl:choose></span></span>
        </li>
      </xsl:for-each>
    </ol>
  </xsl:template>

  <xsl:template match="people">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">cake-candles</xsl:with-param></xsl:call-template>Birthdays kept</h2>
    <xsl:choose>
      <xsl:when test="person">
        <p xmlns=""><xsl:value-of select="@count"/> people, each by the date they remember: <a href="/time/occasions/birthdays.csv" download="birthdays.csv"><xsl:call-template name="icon"><xsl:with-param name="name">download</xsl:with-param></xsl:call-template>download as CSV</a> or <a href="/time/occasions/birthdays.ics" download="birthdays.ics"><xsl:call-template name="icon"><xsl:with-param name="name">download</xsl:with-param></xsl:call-template>as a calendar (.ics)</a>. <a href="/time/birthdays/">Add or change one</a>.</p>
      </xsl:when>
      <xsl:otherwise><p xmlns="">None yet. <a href="/time/birthdays/">Add one</a>.</p></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="ahead" mode="year">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">table-list</xsl:with-param></xsl:call-template>The coming year, in three calendars</h2>
    <div class="scroll" xmlns=""><table class="occasions-table">
      <thead><tr><th scope="col">Gregorian</th><th scope="col">Jalali</th><th scope="col">Hijri</th><th scope="col">Occasion</th><th scope="col">In</th></tr></thead>
      <tbody>
        <xsl:for-each select="occasion">
          <xsl:if test="not(preceding-sibling::occasion[1]) or preceding-sibling::occasion[1]/@jmonth != @jmonth">
            <tr class="month-row"><th colspan="5" scope="rowgroup"><bdi lang="fa"><xsl:value-of select="concat(@jmonthfa, ' ', @jyearfa)"/></bdi></th></tr>
          </xsl:if>
          <tr class="{@kind}">
            <td><a href="/time/day/{@date}/"><xsl:value-of select="concat(@weekday, ' ', @g, ' ', @gmonth, ' ', @gyear)"/></a></td>
            <td lang="fa" dir="rtl"><xsl:value-of select="concat(@jfa, ' ', @jmonthfa)"/></td>
            <td lang="fa" dir="rtl"><xsl:value-of select="concat(@hfa, ' ', @hmonthfa)"/></td>
            <td><xsl:call-template name="kind-icon"/><xsl:if test="@country"><xsl:value-of select="concat(@country, ': ')"/></xsl:if><xsl:value-of select="@name"/>
              <xsl:if test="@holiday = 'yes'"><span class="holiday"> holiday</span></xsl:if>
              <xsl:if test="@remembered"><span class="side"> · remembered as <bdi><xsl:value-of select="@remembered"/></bdi></span></xsl:if><xsl:if test="@notes"><span class="side"> · <xsl:value-of select="@notes"/></span></xsl:if>
              <xsl:if test="@fa != ''"><xsl:text> </xsl:text><span class="side" lang="fa" dir="rtl"><xsl:value-of select="@fa"/></span></xsl:if></td>
            <td class="num"><xsl:value-of select="@in"/> d</td>
          </tr>
        </xsl:for-each>
      </tbody>
    </table></div>
  </xsl:template>

  <!-- ── birthdays: add one, or change, rename or forget one ── -->
  <xsl:template match="birthdays">
    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Add a birthday</h2>
    <form method="post" action="/time/birthdays" class="put birthday-add" xmlns="">
      <label>Name <input name="birthday" required="required" maxlength="80" autocomplete="off"/></label>
      <label>Birthday <input name="day" required="required" placeholder="۱۳ تیر or Aug 9"/></label>
      <label>Notes <input name="notes" maxlength="500" placeholder="optional"/></label>
      <button><xsl:call-template name="icon"><xsl:with-param name="name">plus</xsl:with-param></xsl:call-template>Add</button>
    </form>
    <p class="side" xmlns="">Write the date the way the person remembers it: a Persian month (<bdi lang="fa">۱۳ تیر</bdi>) keeps it in the Jalali calendar, an English one (Aug 9) in the Gregorian. Latin letters for a Jalali month work too (13 Tir). The same name again replaces the date.</p>

    <h2 xmlns=""><xsl:call-template name="icon"><xsl:with-param name="name">cake-candles</xsl:with-param></xsl:call-template><xsl:value-of select="count(person)"/> people, by whose day comes next</h2>
    <p xmlns=""><a href="/time/occasions/birthdays.csv" download="birthdays.csv"><xsl:call-template name="icon"><xsl:with-param name="name">download</xsl:with-param></xsl:call-template>Download as CSV</a> · <a href="/time/occasions/birthdays.ics" download="birthdays.ics"><xsl:call-template name="icon"><xsl:with-param name="name">download</xsl:with-param></xsl:call-template>as a calendar (.ics)</a> · <a href="/time/occasions/">See them on the circle</a></p>
    <div class="birthday-list" xmlns="">
      <xsl:for-each select="person">
        <div class="birthday-row">
          <form method="post" action="/time/birthdays" class="birthday-edit">
            <input type="hidden" name="was" value="{@name}"/>
            <label><span class="visually-hidden">Name</span><input name="birthday" value="{@name}" required="required" maxlength="80" aria-label="Name"/></label>
            <label><span class="visually-hidden">Birthday</span><input name="day" value="{@day}" required="required" aria-label="Birthday of {@name}"><xsl:if test="@calendar = 'jalali'"><xsl:attribute name="dir">rtl</xsl:attribute><xsl:attribute name="lang">fa</xsl:attribute></xsl:if></input></label>
            <label><span class="visually-hidden">Notes</span><input name="notes" value="{@notes}" maxlength="500" placeholder="notes" aria-label="Notes about {@name}"/></label>
            <button><xsl:call-template name="icon"><xsl:with-param name="name">floppy-disk</xsl:with-param></xsl:call-template>Save</button>
          </form>
          <span class="next side">
            <xsl:value-of select="@calendar"/>
            <xsl:if test="@date"> · next <a href="/time/day/{@date}/"><xsl:value-of select="concat(@weekday, ' ', @g, ' ', @gmonth, ' ', @gyear)"/></a>, <bdi lang="fa"><xsl:value-of select="concat(@jfa, ' ', @jmonthfa)"/></bdi>
              · <xsl:choose><xsl:when test="@in = 0">today</xsl:when><xsl:when test="@in = 1">tomorrow</xsl:when><xsl:otherwise>in <xsl:value-of select="@in"/> days</xsl:otherwise></xsl:choose></xsl:if>
          </span>
          <form method="post" action="/time/birthdays" class="birthday-forget">
            <input type="hidden" name="forget" value="{@name}"/>
            <button class="quiet" aria-label="Forget {@name}'s birthday"><xsl:call-template name="icon"><xsl:with-param name="name">trash-can</xsl:with-param></xsl:call-template>Forget</button>
          </form>
        </div>
      </xsl:for-each>
    </div>
  </xsl:template>

  <!-- ── the year on three discs: Gregorian, Jalali and Hijri, stacked, for time.js ──
       The page carries the months and occasions as data; time.js draws the discs in
       3D, lets them be tilted and turned, and twists each calendar between its own
       new year at the top and the days aligned. Without script nothing shows. -->
  <xsl:template match="year" mode="discs">
    <section class="discs" id="discs" data-days="{@days}" data-first="{@first}" data-today="{@today}" data-year="{@id}" xmlns="">
      <h2><xsl:call-template name="icon"><xsl:with-param name="name">layer-group</xsl:with-param></xsl:call-template>The year on three discs</h2>
      <p class="side">The same year in three calendars, one disc each: Gregorian on top, Jalali in the middle, Hijri below. Tilt them apart or lay them flat; turn the slider to let each calendar start its year at the top, or line the days up. Pick a month on any disc to see where it falls on the others.</p>
      <div class="discs-controls">
        <div class="discs-modes" role="group" aria-label="View">
          <button type="button" data-mode="layers" aria-pressed="true"><xsl:call-template name="icon"><xsl:with-param name="name">layer-group</xsl:with-param></xsl:call-template>Layers</button>
          <button type="button" data-mode="flat" aria-pressed="false">Flat</button>
        </div>
        <label class="discs-twist"><span>Each from its own new year</span>
          <input type="range" min="0" max="100" value="100" aria-label="From each calendar's own new year to the days lined up"/>
          <span>Days lined up</span></label>
      </div>
      <svg class="discs-view" viewBox="-430 -330 860 640" tabindex="0" role="img" aria-label="Three discs of the year {@id}: Gregorian, Jalali and Hijri. Drag or use the arrow keys to turn them." xmlns="http://www.w3.org/2000/svg"/>
      <p class="discs-readout" aria-live="polite"></p>
      <ol class="discs-data" hidden="hidden">
        <xsl:for-each select="month">
          <li data-cal="{@calendar}" data-from="{@from}" data-days="{@days}" data-name="{@name}" data-fa="{@fa}" data-year="{@year}" data-day1="{@day1}"/>
        </xsl:for-each>
        <xsl:for-each select="occasion">
          <li data-occasion="{@kind}" data-cal="{@kept}" data-from="{@from}" data-name="{@name}" data-holiday="{@holiday}" data-country="{@country}"/>
        </xsl:for-each>
      </ol>
    </section>
  </xsl:template>

</xsl:stylesheet>
