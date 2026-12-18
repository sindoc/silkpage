<?xml version="1.0" encoding="UTF-8"?>
<!--
  code-to-commit.xsl: the Code to Commit site, from what singine prepares.

    singine commit plan writes   xml/plan.xml           repositories, branches, files, diffs, findings
                                 xml/workspace.rdf      DOAP: the repositories and what each requires
                                 xml/findings.skos.rdf  SKOS: what each kind of finding means
    this stylesheet writes       index.html             the decision: what goes where, in which order
                                 repo/ID.html           one page per repository, with every detail

  Every link has its way back: a repository lists what it needs and what needs
  it, a finding links to its file and the file to its findings, a commit to its
  files and a file to its commit.

  Run with Saxon-HE 12 (make saxon), as `silkpage commit` does:
    java -cp 'tools/saxon/*' net.sf.saxon.Transform -s:OUT/xml/plan.xml -xsl:THIS -o:OUT/index.html
-->
<xsl:stylesheet version="3.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    xmlns:c="urn:singine:commit:1"
    xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
    xmlns:skos="http://www.w3.org/2004/02/skos/core#"
    xmlns:doap="http://usefulinc.com/ns/doap#"
    xmlns:dcterms="http://purl.org/dc/terms/"
    xmlns:cc="https://silkpage.markupware.com/ns/code-to-commit"
    exclude-result-prefixes="#all"
    expand-text="yes">

  <xsl:output method="html" html-version="5" encoding="UTF-8" indent="no"/>

  <xsl:variable name="plan" select="/c:plan"/>
  <xsl:variable name="concepts" select="if ($plan/@concepts) then doc(resolve-uri($plan/@concepts, base-uri($plan))) else ()"/>
  <xsl:variable name="workspace" select="if ($plan/@manifest) then doc(resolve-uri($plan/@manifest, base-uri($plan))) else ()"/>
  <xsl:key name="repo" match="c:repo" use="@id"/>
  <xsl:key name="concept" match="skos:Concept" use="@rdf:about"/>

  <xsl:variable name="verdicts" as="map(xs:string, xs:string)" select="map{
    'blocked': 'Blocked', 'review': 'Look first', 'ready': 'Ready',
    'open': 'Pull request open', 'nothing': 'Nothing to do'}"/>

  <!-- ── pages ─────────────────────────────────────────────────────────── -->

  <xsl:template match="/c:plan">
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="'Code to Commit'"/>
      <xsl:with-param name="up" select="''"/>
      <xsl:with-param name="body">
        <header class="intro">
          <h1>Code to Commit</h1>
          <p class="lead">{cc:summary(.)}</p>
          <p class="when">Looked at <time datetime="{@created}">{cc:when(@created)}</time> in <code>{@workspace}</code>.
            The page shows the repositories as they were then; <code>singine commit pr</code> refuses a repository that changed since.</p>
        </header>

        <section aria-labelledby="order-title">
          <h2 id="order-title">What to push, in this order</h2>
          <xsl:choose>
            <xsl:when test="c:order/c:step">
              <ol class="order">
                <xsl:for-each select="c:order/c:step">
                  <xsl:apply-templates select="key('repo', @repo)" mode="card"/>
                </xsl:for-each>
              </ol>
            </xsl:when>
            <xsl:otherwise><p>Every repository is up to date.</p></xsl:otherwise>
          </xsl:choose>
        </section>

        <xsl:if test="c:repo[@verdict = 'nothing']">
          <section aria-labelledby="quiet-title">
            <h2 id="quiet-title">Nothing to do</h2>
            <ul class="quiet">
              <xsl:for-each select="c:repo[@verdict = 'nothing']">
                <li><a href="repo/{@id}.html">{@name}</a> <span>{c:branch/@current}</span></li>
              </xsl:for-each>
            </ul>
          </section>
        </xsl:if>

        <xsl:call-template name="legend"/>
        <xsl:call-template name="sources"><xsl:with-param name="up" select="''"/></xsl:call-template>
      </xsl:with-param>
    </xsl:call-template>

    <xsl:for-each select="c:repo">
      <xsl:result-document href="repo/{@id}.html">
        <xsl:apply-templates select="." mode="page"/>
      </xsl:result-document>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="page">
    <xsl:param name="title" as="xs:string"/>
    <xsl:param name="up" as="xs:string"/>
    <xsl:param name="body"/>
    <html lang="en">
      <head>
        <meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <title>{$title}</title>
        <link rel="stylesheet" href="{$up}code-to-commit.css"/>
        <script src="{$up}code-to-commit.js" defer="defer"></script>
      </head>
      <body>
        <nav class="top" aria-label="Site"><a href="{$up}index.html">Code to Commit</a></nav>
        <main>
          <xsl:sequence select="$body"/>
        </main>
      </body>
    </html>
  </xsl:template>

  <!-- ── one repository on the first page ──────────────────────────────── -->

  <xsl:template match="c:repo" mode="card">
    <li class="card {@verdict}">
      <div class="card-head">
        <a class="name" href="repo/{@id}.html">{@name}</a>
        <xsl:call-template name="verdict"/>
      </div>
      <p class="route">
        <code>{c:branch/@current}</code> → <code>{(c:branch/@base[. != ''], c:branch/@default)[1]}</code>
        <xsl:if test="@github"> on <a href="{@url}">{@github}</a></xsl:if>
        <xsl:if test="@visibility = 'PUBLIC'"> <span class="public">public</span></xsl:if>
      </p>
      <p class="counts">{cc:count(count(c:files/c:file[@committed = 'false']), 'uncommitted file')},
        {cc:count(count(c:commits/c:commit), 'commit')}<xsl:if test="c:commits/c:commit[@pushed = 'false']">
        ({count(c:commits/c:commit[@pushed = 'false'])} not pushed)</xsl:if><xsl:if test="c:pr">,
        <a href="{c:pr/@url}">#{c:pr/@number}</a> {lower-case(c:pr/@state)}</xsl:if></p>
      <xsl:call-template name="severities"/>
      <xsl:call-template name="relations"><xsl:with-param name="up" select="'repo/'"/><xsl:with-param name="brief" select="true()"/></xsl:call-template>
      <xsl:if test="c:steps/c:step">
        <p class="next">Next: {c:steps/c:step[1]}</p>
      </xsl:if>
    </li>
  </xsl:template>

  <xsl:template name="verdict">
    <span class="verdict {@verdict}">{$verdicts(string(@verdict))}</span>
  </xsl:template>

  <xsl:template name="severities">
    <xsl:variable name="f" select="c:findings/c:finding"/>
    <xsl:if test="$f[@severity != 'info']">
      <ul class="severities">
        <xsl:for-each select="('block', 'review')">
          <xsl:variable name="s" select="."/>
          <xsl:variable name="n" select="count($f[@severity = $s])"/>
          <xsl:if test="$n">
            <li class="{$s}">{$n} {lower-case(cc:label('urn:singine:commit:finding#' || $s))}</li>
          </xsl:if>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

  <!-- needs and needed by: the same relation, read from both ends -->
  <xsl:template name="relations">
    <xsl:param name="up" as="xs:string"/>
    <xsl:param name="brief" as="xs:boolean" select="false()"/>
    <xsl:variable name="me" select="."/>
    <xsl:variable name="needed-by" select="$plan/c:repo[c:requires/@repo = $me/@id]"/>
    <xsl:if test="c:requires or $needed-by">
      <dl class="relations">
        <xsl:if test="c:requires">
          <dt>Needs</dt>
          <dd>
            <xsl:for-each select="c:requires">
              <xsl:variable name="other" select="key('repo', @repo)"/>
              <a href="{$up}{@repo}.html">{$other/@name}</a>
              <span class="source">{@source}</span>
              <xsl:if test="not($brief) and c:evidence">
                <ul class="evidence">
                  <xsl:for-each select="c:evidence">
                    <li><a href="#{cc:file-id(@file)}"><code>{@file}:{@line}</code></a> <code class="line">{.}</code></li>
                  </xsl:for-each>
                </ul>
              </xsl:if>
              <xsl:if test="position() != last()">, </xsl:if>
            </xsl:for-each>
          </dd>
        </xsl:if>
        <xsl:if test="$needed-by">
          <dt>Needed by</dt>
          <dd>
            <xsl:for-each select="$needed-by">
              <a href="{$up}{@id}.html">{@name}</a>
              <xsl:if test="position() != last()">, </xsl:if>
            </xsl:for-each>
          </dd>
        </xsl:if>
      </dl>
    </xsl:if>
  </xsl:template>

  <!-- ── one page per repository ───────────────────────────────────────── -->

  <xsl:template match="c:repo" mode="page">
    <xsl:variable name="b" select="c:branch"/>
    <xsl:variable name="doap" select="$workspace//doap:Project[@rdf:about = current()/@about]"/>
    <xsl:call-template name="page">
      <xsl:with-param name="title" select="@name || ' · Code to Commit'"/>
      <xsl:with-param name="up" select="'../'"/>
      <xsl:with-param name="body">
        <header class="intro">
          <p class="crumbs"><a href="../index.html">All repositories</a></p>
          <h1>{@name} <xsl:call-template name="verdict"/></h1>
          <xsl:for-each select="($doap/doap:shortdesc, c:description)[1]">
            <p class="lead">{.}</p>
          </xsl:for-each>
        </header>

        <dl class="facts">
          <dt>Repository</dt>
          <dd><xsl:choose>
            <xsl:when test="@github"><a href="{@url}">{@github}</a></xsl:when>
            <xsl:otherwise>not on GitHub</xsl:otherwise>
          </xsl:choose><xsl:if test="@visibility[. != '']"> · {lower-case(@visibility)}</xsl:if></dd>
          <dt>On this computer</dt><dd><code>{@path}</code></dd>
          <dt>Branch</dt>
          <dd><code>{$b/@current}</code><xsl:choose>
            <xsl:when test="$b/@upstream"> · {cc:count(xs:integer($b/@ahead), 'commit')} not pushed<xsl:if test="$b/@behind != '0'">, {$b/@behind} on GitHub not here</xsl:if></xsl:when>
            <xsl:when test="$b/@current != $b/@default"> · not on GitHub yet</xsl:when>
          </xsl:choose></dd>
          <dt>Into</dt>
          <dd><code>{($b/@base[. != ''], $b/@default)[1]}</code>
            <xsl:if test="$b/@builds-on[. != '']"> (its pull request is still open, so this one builds on it)</xsl:if>
            <xsl:if test="$b/@behind-base != '0'"> · {cc:count(xs:integer($b/@behind-base), 'commit')} there that this branch does not have</xsl:if></dd>
          <dt>Conflicts</dt>
          <dd>{map{'no': 'None with the base', 'yes': 'Yes: see the findings', 'unknown': 'Not known'}(string($b/@conflicts))}</dd>
          <xsl:if test="c:pr">
            <dt>Pull request</dt>
            <dd><a href="{c:pr/@url}">#{c:pr/@number} {c:pr/@title}</a> · {lower-case(c:pr/@state)}<xsl:if test="c:pr/@checks != '0'"> · {c:pr/@checks} checks<xsl:if test="c:pr/@failing != '0'">, <strong>{c:pr/@failing} failing</strong></xsl:if><xsl:if test="c:pr/@pending != '0'">, {c:pr/@pending} running</xsl:if></xsl:if></dd>
          </xsl:if>
        </dl>

        <xsl:call-template name="relations"><xsl:with-param name="up" select="''"/></xsl:call-template>

        <xsl:if test="c:steps/c:step">
          <section aria-labelledby="steps-title">
            <h2 id="steps-title">Steps</h2>
            <ol class="steps">
              <xsl:for-each select="c:steps/c:step">
                <li class="{@kind}">{.}
                  <xsl:if test="@command[. != '']">
                    <xsl:choose>
                      <xsl:when test="starts-with(@command, 'https://')"><a href="{@command}">{@command}</a></xsl:when>
                      <xsl:otherwise><span class="command"><code>{@command}</code><button type="button" class="copy" data-copy="{@command}">Copy</button></span></xsl:otherwise>
                    </xsl:choose>
                  </xsl:if>
                </li>
              </xsl:for-each>
            </ol>
          </section>
        </xsl:if>

        <xsl:if test="c:test">
          <section aria-labelledby="test-title">
            <h2 id="test-title">Tests: {if (c:test/@exit = '0') then 'passed' else 'failed'}</h2>
            <p><code>{c:test/@command}</code></p>
            <pre class="output">{c:test}</pre>
          </section>
        </xsl:if>

        <xsl:if test="c:findings/c:finding">
          <section aria-labelledby="findings-title">
            <h2 id="findings-title">Findings</h2>
            <xsl:for-each-group select="c:findings/c:finding" group-by="@severity">
              <xsl:sort select="index-of(('block', 'review', 'info'), current-grouping-key())"/>
              <h3 class="{current-grouping-key()}">{cc:label('urn:singine:commit:finding#' || current-grouping-key())}</h3>
              <xsl:for-each-group select="current-group()" group-by="@concept">
                <details class="finding {current-group()[1]/@severity}">
                  <xsl:if test="current-group()[1]/@severity != 'info'"><xsl:attribute name="open">open</xsl:attribute></xsl:if>
                  <summary>{cc:label(current-grouping-key())} <span class="n">{count(current-group())}</span></summary>
                  <p class="definition">{cc:definition(current-grouping-key())}</p>
                  <ul>
                    <xsl:for-each select="current-group()">
                      <li id="{cc:finding-id(.)}"><a href="#{cc:file-id(@file)}"><code>{@file}<xsl:if test="@line != ''">:{@line}</xsl:if></code></a> {.}</li>
                    </xsl:for-each>
                  </ul>
                </details>
              </xsl:for-each-group>
            </xsl:for-each-group>
          </section>
        </xsl:if>

        <xsl:if test="c:commits/c:commit">
          <section aria-labelledby="commits-title">
            <h2 id="commits-title">Commits not in {($b/@base[. != ''], $b/@default)[1]} yet</h2>
            <ol class="commits">
              <xsl:for-each select="c:commits/c:commit">
                <li id="c-{substring(@sha, 1, 7)}">
                  <strong>{.}</strong>
                  <span class="by"><code>{substring(@sha, 1, 7)}</code> · {@author} · {@date} · {if (@pushed = 'true') then 'on GitHub' else 'only here'}</span>
                  <span class="touches">
                    <xsl:for-each select="c:file">
                      <a href="#{cc:file-id(@path)}">{@path}</a><xsl:if test="position() != last()"> · </xsl:if>
                    </xsl:for-each>
                  </span>
                </li>
              </xsl:for-each>
            </ol>
          </section>
        </xsl:if>

        <xsl:if test="c:files/c:file">
          <section aria-labelledby="files-title">
            <h2 id="files-title">Files</h2>
            <p class="filter"><label><input type="checkbox" id="only-findings"/> Only files with findings</label></p>
            <xsl:for-each-group select="c:files/c:file" group-by="@group">
              <h3 class="group">{current-grouping-key()} <span class="n">{count(current-group())}</span></h3>
              <xsl:apply-templates select="current-group()"/>
            </xsl:for-each-group>
          </section>
        </xsl:if>

        <xsl:if test="c:kept-out/c:file">
          <section aria-labelledby="kept-title">
            <h2 id="kept-title">Kept out on purpose</h2>
            <p>The workspace file says these stay off GitHub. They are not counted above, and <code>singine commit pr</code> leaves them alone.</p>
            <ul class="kept">
              <xsl:for-each select="c:kept-out/c:file"><li><code>{@path}</code> <span class="status">{@status}</span></li></xsl:for-each>
            </ul>
          </section>
        </xsl:if>

        <xsl:call-template name="sources"><xsl:with-param name="up" select="'../'"/></xsl:call-template>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="c:file[parent::c:files]">
    <xsl:variable name="findings" select="ancestor::c:repo/c:findings/c:finding[@file = current()/@path]"/>
    <details class="file" id="{cc:file-id(@path)}" data-findings="{count($findings[@severity != 'info'])}">
      <xsl:if test="$findings[@severity = 'block']"><xsl:attribute name="open">open</xsl:attribute></xsl:if>
      <summary>
        <span class="path">{@path}</span>
        <span class="status {@status}">{if (@committed = 'true') then 'committed' else @status}</span>
        <xsl:if test="@added != '' or @removed != ''"><span class="lines"><ins>+{@added}</ins> <del>−{@removed}</del></span></xsl:if>
        <xsl:for-each select="$findings[@severity != 'info']"><a class="flag {@severity}" href="#{cc:finding-id(.)}">{cc:label(@concept)}</a></xsl:for-each>
      </summary>
      <xsl:if test="@commit != ''">
        <p class="in">In commit <a href="#c-{substring(@commit, 1, 7)}"><code>{substring(@commit, 1, 7)}</code></a><xsl:if test="@committed = 'false'">, and changed again since</xsl:if>.</p>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="c:diff">
          <pre class="diff"><code><xsl:for-each select="c:diff/c:line"><span class="{@kind}"><xsl:if test="@n"><xsl:attribute name="data-n" select="@n"/></xsl:if>{.}</span></xsl:for-each></code></pre>
          <xsl:if test="xs:integer(c:diff/@total) gt count(c:diff/c:line)">
            <p class="cut">The first {count(c:diff/c:line)} of {c:diff/@total} lines.</p>
          </xsl:if>
        </xsl:when>
        <xsl:when test="@binary = 'true'"><p class="cut">Binary, {format-number(xs:integer(@size), '#,##0')} bytes.</p></xsl:when>
        <xsl:when test="@status = 'deleted'"><p class="cut">Deleted.</p></xsl:when>
        <xsl:otherwise><p class="cut">No text changes to show.</p></xsl:otherwise>
      </xsl:choose>
    </details>
  </xsl:template>

  <!-- ── what the page is made of ──────────────────────────────────────── -->

  <xsl:template name="legend">
    <xsl:if test="$concepts">
      <section aria-labelledby="legend-title">
        <h2 id="legend-title">What the findings mean</h2>
        <dl class="legend">
          <xsl:for-each select="$concepts//skos:Concept[skos:broader]">
            <dt class="{substring-after(skos:broader/@rdf:resource, '#')}">{skos:prefLabel}</dt>
            <dd>{skos:definition}</dd>
          </xsl:for-each>
        </dl>
      </section>
    </xsl:if>
  </xsl:template>

  <xsl:template name="sources">
    <xsl:param name="up" as="xs:string"/>
    <footer class="sources">
      <p>Made by SilkPage from what singine found:
        <a href="{$up}xml/plan.xml">plan.xml</a> (repositories, files, findings)<xsl:if test="$workspace">,
        <a href="{$up}xml/workspace.rdf">workspace.rdf</a> (DOAP and DCTerms: the repositories and what each requires)</xsl:if><xsl:if test="$concepts">,
        <a href="{$up}xml/findings.skos.rdf">findings.skos.rdf</a> (SKOS: the kinds of finding)</xsl:if>.</p>
    </footer>
  </xsl:template>

  <!-- ── functions ─────────────────────────────────────────────────────── -->

  <xsl:function name="cc:label" as="xs:string">
    <xsl:param name="uri" as="xs:string"/>
    <xsl:sequence select="string((key('concept', $uri, $concepts)/skos:prefLabel, substring-after($uri, '#'))[1])"/>
  </xsl:function>

  <xsl:function name="cc:definition" as="xs:string">
    <xsl:param name="uri" as="xs:string"/>
    <xsl:sequence select="string(key('concept', $uri, $concepts)/skos:definition)"/>
  </xsl:function>

  <xsl:function name="cc:file-id" as="xs:string">
    <xsl:param name="path" as="xs:string"/>
    <xsl:sequence select="'f-' || replace($path, '[^A-Za-z0-9_-]', '_')"/>
  </xsl:function>

  <xsl:function name="cc:finding-id" as="xs:string">
    <xsl:param name="f" as="element(c:finding)"/>
    <xsl:sequence select="'x-' || count($f/preceding-sibling::c:finding)"/>
  </xsl:function>

  <xsl:function name="cc:count" as="xs:string">
    <xsl:param name="n" as="xs:integer"/>
    <xsl:param name="word" as="xs:string"/>
    <xsl:sequence select="$n || ' ' || $word || (if ($n = 1) then '' else 's')"/>
  </xsl:function>

  <xsl:function name="cc:when" as="xs:string">
    <xsl:param name="iso" as="xs:string"/>
    <xsl:sequence select="format-dateTime(adjust-dateTime-to-timezone(xs:dateTime($iso)), '[D] [MNn] [Y] at [H01]:[m01]')"/>
  </xsl:function>

  <xsl:function name="cc:summary" as="xs:string">
    <xsl:param name="plan" as="element(c:plan)"/>
    <xsl:variable name="work" select="$plan/c:repo[@verdict != 'nothing']"/>
    <xsl:variable name="blocked" select="$work[@verdict = 'blocked']"/>
    <xsl:variable name="review" select="$work[@verdict = 'review']"/>
    <xsl:sequence select="if (empty($work)) then 'Nothing to commit or push.'
      else string-join((
        cc:count(count($work), 'repository') => replace('repositorys', 'repositories') || ' with work to push.',
        if ($blocked) then (count($blocked) || ' blocked: ' || string-join($blocked/@name, ', ') || '.') else (),
        if ($review) then (count($review) || ' to look at first: ' || string-join($review/@name, ', ') || '.') else (),
        if ($work[@verdict = 'ready']) then ('Ready: ' || string-join($work[@verdict = 'ready']/@name, ', ') || '.') else ()
      ), ' ')"/>
  </xsl:function>

</xsl:stylesheet>
