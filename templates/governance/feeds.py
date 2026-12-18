"""RSS and Atom feeds for SilkPage: follow, fetch, read.

Understands RSS 2.0 (with iTunes and Podcast Index tags), RSS 1.0 and Atom 1.0.
A feed is fetched when it is followed, and again when its page is opened more
than FRESH seconds later, politely (If-None-Match, If-Modified-Since). What a
feed says in HTML is cleaned to a short list of harmless elements before it is
stored, so the pages never carry a feed's scripts, styles or frames.

State: $SILKPAGE_STATE/feeds/ (default ~/.silkpage/feeds/). Standard library only.
"""

import hashlib
import json
import os
import re
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from html.parser import HTMLParser
from pathlib import Path

FRESH = 30 * 60
MAX_FEED = 20 * 1024 * 1024
MAX_ITEMS = 500
AGENT = "SilkPage feed reader"
READER = 1          # raise when parse() changes, so stored feeds are read again

ATOM = "http://www.w3.org/2005/Atom"
RSS1 = "http://purl.org/rss/1.0/"
ITUNES = "http://www.itunes.com/dtds/podcast-1.0.dtd"
CONTENT = "http://purl.org/rss/1.0/modules/content/"
DC = "http://purl.org/dc/elements/1.1/"
PODCAST = "https://podcastindex.org/namespace/1.0"
XHTML = "http://www.w3.org/1999/xhtml"


class FeedError(Exception):
    pass


# Feeds singine makes, such as the one of Dropbox's 00-RAW, are followed as
# singine:/PATH and fetched through this: (path) -> (status, body). SilkPage sets
# it, with its own certificate, when it knows where singine is.
LOCAL = None


def home() -> Path:
    return Path(os.environ.get("SILKPAGE_STATE", Path.home() / ".silkpage")) / "feeds"


def key_of(text: str) -> str:
    return hashlib.sha256(text.encode()).hexdigest()[:16]


def stamp(moment: datetime) -> str:
    return moment.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def write(path: Path, value) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(f".{os.getpid()}.tmp")
    temporary.write_text(json.dumps(value, ensure_ascii=False, indent=1))
    temporary.replace(path)


# ── following ────────────────────────────────────────────────────────────────

def subscriptions() -> list:
    try:
        return json.loads((home() / "feeds.json").read_text())["feeds"]
    except (OSError, ValueError, KeyError):
        return []


def subscribe(url: str) -> str:
    """Follow a feed; fetches it now, so a wrong address is known at once."""
    url = url.strip()
    if url.startswith("singine:/"):
        if LOCAL is None or not re.fullmatch(r"singine:(/(?!\.+(/|$))[A-Za-z0-9._-]+)+", url):
            raise FeedError("That is not a feed singine makes.")
    elif urllib.parse.urlsplit(url).scheme not in ("http", "https") or not urllib.parse.urlsplit(url).hostname:
        raise FeedError("A feed address starts with https:// or http://.")
    key = key_of(url)
    if any(s["key"] == key for s in subscriptions()):
        return key
    refresh(key, url=url, force=True)
    write(home() / "feeds.json", {"feeds": subscriptions() + [{"key": key, "url": url, "added": stamp(datetime.now())}]})
    return key


def unsubscribe(key: str) -> None:
    write(home() / "feeds.json", {"feeds": [s for s in subscriptions() if s["key"] != key]})
    (home() / f"{key}.json").unlink(missing_ok=True)


def url_of(key: str) -> str:
    for s in subscriptions():
        if s["key"] == key:
            return s["url"]
    raise KeyError(key)


def load(key: str):
    try:
        return json.loads((home() / f"{key}.json").read_text())
    except (OSError, ValueError):
        return None


def refresh(key: str, url: str = None, force: bool = False) -> dict:
    """The feed, fetched again when it is older than FRESH (or when forced).

    A failed fetch keeps what was there and says why, in "error"."""
    url = url or url_of(key)
    known = load(key)
    if known and not force and time.time() - known["checked"] < FRESH:
        return known
    try:
        current = known and known.get("reader") == READER
        status, body, headers = fetch(url, *((known["etag"], known["modified"]) if current else ("", "")))
    except FeedError as exc:
        if not known:
            raise
        known.update(error=str(exc), checked=time.time())
        write(home() / f"{key}.json", known)
        return known
    if status == 304:
        known.update(error="", checked=time.time())
    else:
        known = {**parse(body, url), "reader": READER, "key": key, "url": url, "etag": headers.get("ETag", ""),
                 "modified": headers.get("Last-Modified", ""), "error": "",
                 "checked": time.time(), "fetched": stamp(datetime.now())}
    write(home() / f"{key}.json", known)
    return known


def fetch(url: str, etag: str = "", modified: str = ""):
    if url.startswith("singine:"):
        if LOCAL is None:
            raise FeedError("This feed is made by singine, which SilkPage cannot reach from here.")
        try:
            status, body = LOCAL(url[len("singine:"):])
        except OSError as exc:
            raise FeedError(f"Singine is not answering ({exc}); run: singine up")
        if status != 200:
            reason = re.sub(r"<[^>]+>|\s+", " ", body.decode("utf-8", "replace")).strip()
            raise FeedError(f"Singine could not make the feed: {reason[-300:]}")
        return 200, body, {}
    ask = urllib.request.Request(url, headers={
        "User-Agent": AGENT,
        "Accept": "application/rss+xml, application/atom+xml, application/xml;q=0.9, text/xml;q=0.8, */*;q=0.1"})
    if etag:
        ask.add_header("If-None-Match", etag)
    if modified:
        ask.add_header("If-Modified-Since", modified)
    try:
        with urllib.request.urlopen(ask, timeout=30) as answer:
            body = answer.read(MAX_FEED + 1)
            if len(body) > MAX_FEED:
                raise FeedError("The feed is larger than 20 MB.")
            return answer.status, body, answer.headers
    except urllib.error.HTTPError as exc:
        if exc.code == 304:
            return 304, b"", exc.headers
        raise FeedError(f"The feed's server answered {exc.code} {exc.reason}.")
    except (urllib.error.URLError, OSError, ValueError) as exc:
        raise FeedError(f"The feed could not be fetched: {getattr(exc, 'reason', exc)}.")


# ── reading ──────────────────────────────────────────────────────────────────

def parse(body: bytes, url: str) -> dict:
    """{title, link, description (clean HTML), image, format, items: […]} from RSS or Atom."""
    if b"<!ENTITY" in body:
        raise FeedError("The feed declares XML entities, which SilkPage does not read.")
    try:
        root = ET.fromstring(body)
    except ET.ParseError as exc:
        raise FeedError(f"The feed is not well-formed XML ({exc}).")
    kind = local(root.tag)
    if kind == "feed" and ns(root.tag) == ATOM:
        feed = atom(root, url)
    elif kind == "rss" and root.find("channel") is not None:
        feed = rss(root.find("channel"), root.find("channel").findall("item"), url, "RSS " + root.get("version", "2.0"))
    elif kind == "RDF" and root.find(f"{{{RSS1}}}channel") is not None:
        feed = rss(root.find(f"{{{RSS1}}}channel"), root.findall(f"{{{RSS1}}}item"), url, "RSS 1.0")
    else:
        raise FeedError("This is XML, but not an RSS or Atom feed.")
    seen, items = set(), []
    for item in feed["items"]:
        if item["key"] not in seen:
            seen.add(item["key"])
            items.append(item)
    items.sort(key=lambda i: i["date"], reverse=True)
    feed["items"] = items[:MAX_ITEMS]
    feed["updated"] = feed["items"][0]["date"] if feed["items"] else ""
    return feed


def local(tag) -> str:
    return tag.rpartition("}")[2] if isinstance(tag, str) else ""


def ns(tag) -> str:
    return tag[1:].partition("}")[0] if isinstance(tag, str) and tag.startswith("{") else ""


def text(e) -> str:
    return "".join(e.itertext()).strip() if e is not None else ""


def first(e, *names):
    """The first child named one of `names`, without namespace or in the RSS 1.0 one."""
    for name in names:
        for candidate in (name, f"{{{RSS1}}}{name}"):
            found = e.find(candidate)
            if found is not None:
                return found
    return None


def absolute(base: str, link: str, schemes=("http", "https")) -> str:
    link = (link or "").strip()
    if not link:
        return ""
    joined = urllib.parse.urljoin(base, link)
    return joined if urllib.parse.urlsplit(joined).scheme in schemes else ""


def rfc822(value: str) -> str:
    try:
        return stamp(parsedate_to_datetime(value)) if value else ""
    except (TypeError, ValueError, IndexError, OverflowError):
        return iso(value)


def iso(value: str) -> str:
    try:
        moment = datetime.fromisoformat(value.strip().replace("Z", "+00:00"))
        return stamp(moment if moment.tzinfo else moment.replace(tzinfo=timezone.utc))
    except (AttributeError, ValueError):
        return ""


def duration(value: str) -> str:
    """itunes:duration (2866, 47:46 or 0:47:46) as h:mm:ss or m:ss."""
    parts = value.strip().split(":") if value else []
    if not parts or not all(p.isdigit() for p in parts) or len(parts) > 3:
        return ""
    seconds = 0
    for p in parts:
        seconds = seconds * 60 + int(p)
    h, rest = divmod(seconds, 3600)
    return f"{h}:{rest // 60:02}:{rest % 60:02}" if h else f"{rest // 60}:{rest % 60:02}"


def item(*, base, title, link, guid, date, author, html, audio=None, image="", length="", transcript=""):
    content = clean(html, base)
    spaced = re.sub(r"(</(?:p|li|h3|h4|blockquote|pre|dt|dd|figcaption)>|<br />|<hr />)", r"\1 ", content)
    summary = re.sub(r"\s+", " ", "".join(ET.fromstring(spaced).itertext())).strip()
    return {"key": key_of(guid or link or title + date), "title": title or "(untitled)", "link": link, "date": date,
            "author": author, "duration": length, "image": image, "transcript": transcript,
            "audio": audio or {}, "content": content,
            "summary": summary if len(summary) <= 280 else summary[:279].rsplit(" ", 1)[0] + "…"}


def rss(channel, entries, url, version) -> dict:
    def itunes(e, name):
        return e.find(f"{{{ITUNES}}}{name}")

    def image_of(e):
        picture, logo = itunes(e, "image"), first(e, "image")
        if picture is not None:
            return absolute(url, picture.get("href", ""))
        return absolute(url, text(first(logo, "url"))) if logo is not None else ""

    items = []
    for e in entries:
        link = absolute(url, text(first(e, "link")))
        enclosure = first(e, "enclosure")
        audio = None
        if enclosure is not None and absolute(url, enclosure.get("url", "")):
            audio = {"url": absolute(url, enclosure.get("url")), "type": enclosure.get("type", ""),
                     "length": enclosure.get("length", "")}
        transcript = e.find(f"{{{PODCAST}}}transcript")
        items.append(item(
            base=link or url, title=strip(text(first(e, "title"))), link=link, guid=text(first(e, "guid")),
            date=rfc822(text(first(e, "pubDate"))) or iso(text(e.find(f"{{{DC}}}date"))),
            author=text(itunes(e, "author")) or text(e.find(f"{{{DC}}}creator")) or text(first(e, "author")),
            html=text(e.find(f"{{{CONTENT}}}encoded")) or text(first(e, "description")), audio=audio,
            image=image_of(e),
            length=duration(text(itunes(e, "duration"))),
            transcript=absolute(url, transcript.get("url", "")) if transcript is not None else ""))
    link = absolute(url, text(first(channel, "link")))
    return {"format": version, "title": strip(text(first(channel, "title"))) or url, "link": link,
            "description": clean(text(first(channel, "description")), link or url),
            "image": image_of(channel), "items": items}


def atom(feed, url) -> dict:
    def a(e, name):
        return e.find(f"{{{ATOM}}}{name}")

    def words(e) -> str:
        """An Atom text construct as plain text."""
        if e is None:
            return ""
        return strip(as_html(e)) if e.get("type") in ("html", "xhtml") else text(e)

    def link(e, rel="alternate"):
        for l in e.findall(f"{{{ATOM}}}link"):
            if l.get("rel", "alternate") == rel:
                return l
        return None

    def href(e, rel="alternate"):
        found = link(e, rel)
        return absolute(url, found.get("href", "")) if found is not None else ""

    items = []
    for e in feed.findall(f"{{{ATOM}}}entry"):
        enclosure = link(e, "enclosure")
        audio = None
        if enclosure is not None and href(e, "enclosure"):
            audio = {"url": href(e, "enclosure"), "type": enclosure.get("type", ""),
                     "length": enclosure.get("length", "")}
        body = a(e, "content") if a(e, "content") is not None else a(e, "summary")
        items.append(item(
            base=href(e) or url, title=words(a(e, "title")), link=href(e), guid=text(a(e, "id")),
            date=iso(text(a(e, "published"))) or iso(text(a(e, "updated"))),
            author=", ".join(text(a(p, "name")) for p in e.findall(f"{{{ATOM}}}author")),
            html=as_html(body), audio=audio))
    return {"format": "Atom 1.0", "title": words(a(feed, "title")) or url, "link": href(feed),
            "description": clean(as_html(a(feed, "subtitle")), href(feed) or url),
            "image": absolute(url, text(a(feed, "logo")) or text(a(feed, "icon"))), "items": items}


def as_html(e) -> str:
    """An Atom text construct, or any element, as HTML."""
    if e is None:
        return ""
    kind = e.get("type", "text")
    if kind == "xhtml":
        copy = ET.fromstring(ET.tostring(e))
        for node in copy.iter():
            node.tag = local(node.tag)
        inner = copy.find("div") if copy.find("div") is not None else copy
        return (inner.text or "") + "".join(ET.tostring(c, encoding="unicode") for c in inner)
    if kind in ("html", "text/html"):
        return text(e)
    return "".join(f"<p>{escape(p)}</p>" for p in re.split(r"\n\s*\n", text(e)) if p.strip())


def escape(s: str) -> str:
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def strip(html: str) -> str:
    """HTML (or text) as plain text, for titles."""
    return re.sub(r"\s+", " ", "".join(ET.fromstring(clean(html, "")).itertext())).strip() if "<" in html or "&" in html \
        else re.sub(r"\s+", " ", html).strip()


# ── cleaning a feed's HTML ───────────────────────────────────────────────────

KEEP = {"p", "br", "a", "em", "strong", "ul", "ol", "li", "blockquote", "pre", "code", "hr", "img",
        "figure", "figcaption", "h3", "h4", "sup", "sub", "q", "cite", "dl", "dt", "dd"}
RENAME = {"b": "strong", "i": "em", "h1": "h3", "h2": "h3", "h5": "h4", "h6": "h4", "tt": "code"}
DROP = {"script", "style", "iframe", "object", "embed", "noscript", "template", "svg", "math", "form",
        "head", "title", "textarea", "select", "button", "audio", "video", "canvas"}
VOID = {"br", "hr", "img"}
CONTROL = re.compile("[^\t\n\r\u0020-\ud7ff\ue000-\ufffd\U00010000-\U0010ffff]")


class Cleaner(HTMLParser):
    def __init__(self, base: str):
        super().__init__(convert_charrefs=True)
        self.base = base
        self.root = ET.Element("content")
        self.open = [self.root]
        self.skipping = 0

    def handle_starttag(self, tag, attributes):
        if tag in DROP and tag not in VOID:
            self.skipping += 1
        if self.skipping:
            return
        name = RENAME.get(tag, tag)
        if name not in KEEP:
            return                                      # unknown elements vanish, their text stays
        attributes = dict(attributes)
        e = ET.Element(name)
        if name == "a":
            link = absolute(self.base, attributes.get("href"), ("http", "https", "mailto"))
            if link:
                e.set("href", link)
                e.set("rel", "noopener noreferrer nofollow")
        elif name == "img":
            source = absolute(self.base, attributes.get("src"), ("https",))
            if not source:
                return
            e.set("src", source)
            e.set("alt", CONTROL.sub("", attributes.get("alt") or ""))
            e.set("loading", "lazy")
        self.open[-1].append(e)
        if name not in VOID:
            self.open.append(e)

    def handle_startendtag(self, tag, attributes):
        self.handle_starttag(tag, attributes)
        if tag not in VOID:
            self.handle_endtag(tag)

    def handle_endtag(self, tag):
        if tag in DROP and tag not in VOID:
            self.skipping = max(0, self.skipping - 1)
            return
        if self.skipping:
            return
        name = RENAME.get(tag, tag)
        for depth in range(len(self.open) - 1, 0, -1):
            if self.open[depth].tag == name:
                del self.open[depth:]
                return

    def handle_data(self, data):
        if self.skipping:
            return
        data = CONTROL.sub("", data)
        parent = self.open[-1]
        if len(parent):
            parent[-1].tail = (parent[-1].tail or "") + data
        else:
            parent.text = (parent.text or "") + data


def clean(html: str, base: str) -> str:
    """`html` reduced to KEEP, inside <content>, as a string."""
    cleaner = Cleaner(base)
    cleaner.feed(html or "")
    cleaner.close()
    return ET.tostring(cleaner.root, encoding="unicode")


# ── sources of topics: items not made topics yet ─────────────────────────────

def ref_of(feed_key: str, item_key: str) -> str:
    """How a topic names the item it was made from."""
    return f"feed:{feed_key}/{item_key}"


def dismissed() -> set:
    try:
        return set(json.loads((home() / "dismissed.json").read_text()))
    except (OSError, ValueError):
        return set()


def dismiss(ref: str) -> None:
    if not re.fullmatch(r"(feed:[0-9a-f]{16}/[0-9a-f]{16}|kafka:[A-Za-z0-9._-]{1,249}/\d{1,9}/\d{1,18})", ref):
        raise FeedError("That is not an item of a feed.")
    write(home() / "dismissed.json", sorted(dismissed() | {ref}))


def candidates(known: set, per_feed: int = 8) -> ET.Element:
    """Per feed, the newest items that are neither topics (refs in `known`) nor dismissed."""
    skip = known | dismissed()
    found = ET.Element("sources")
    for s in subscriptions():
        data = load(s["key"]) or {}
        waiting = [i for i in data.get("items", []) if ref_of(s["key"], i["key"]) not in skip]
        feed = ET.SubElement(found, "feed", key=s["key"], title=data.get("title", s["url"]),
                             image=data.get("image", ""), waiting=str(len(waiting)), error=data.get("error", ""))
        for i in waiting[:per_feed]:
            e = ET.SubElement(feed, "item", key=i["key"], ref=ref_of(s["key"], i["key"]), title=i["title"],
                              date=i["date"], duration=i["duration"], link=i["link"])
            ET.SubElement(e, "summary").text = i["summary"]
    return found


# ── for the pages ────────────────────────────────────────────────────────────

def listing() -> ET.Element:
    found = ET.Element("feeds")
    for s in subscriptions():
        data = load(s["key"]) or {}
        ET.SubElement(found, "feed", key=s["key"], url=s["url"], title=data.get("title", s["url"]),
                      image=data.get("image", ""), updated=data.get("updated", ""),
                      count=str(len(data.get("items", []))), error=data.get("error", ""))
    return found


def page(data: dict) -> ET.Element:
    e = ET.Element("feed", {k: data[k] for k in ("key", "url", "title", "link", "image", "updated", "fetched",
                                                 "error", "format")})
    description = ET.fromstring(data["description"])
    description.tag = "description"
    e.append(description)
    for i in data["items"]:
        entry = ET.SubElement(e, "item", key=i["key"], title=i["title"], date=i["date"], duration=i["duration"],
                              author=i["author"], audio=i["audio"].get("url", ""))
        ET.SubElement(entry, "summary").text = i["summary"]
    return e


def entry(data: dict, key: str) -> ET.Element:
    for i in data["items"]:
        if i["key"] == key:
            e = ET.Element("entry", feed=data["key"], feedtitle=data["title"], key=key, title=i["title"],
                           ref=ref_of(data["key"], key),
                           link=i["link"], date=i["date"], duration=i["duration"], author=i["author"],
                           image=i["image"] or data["image"], transcript=i["transcript"],
                           audio=i["audio"].get("url", ""), audiotype=i["audio"].get("type", ""))
            e.append(ET.fromstring(i["content"]))
            return e
    raise KeyError(key)


# ── command line: silkpage feed … ────────────────────────────────────────────

def add_feed_parser(sub) -> None:
    p = sub.add_parser("feed", help="follow RSS and Atom feeds; read them at /feeds/ of silkpage serve")
    commands = p.add_subparsers(dest="feed_command", required=True)
    c = commands.add_parser("add", help="follow a feed")
    c.add_argument("url")
    commands.add_parser("list", help="the feeds you follow")
    commands.add_parser("refresh", help="fetch every feed again")
    c = commands.add_parser("remove", help="stop following a feed")
    c.add_argument("key")
    c = commands.add_parser("items", help="a feed's latest items")
    c.add_argument("key")
    p.set_defaults(func=command)


def command(args) -> int:
    try:
        if args.feed_command == "add":
            key = subscribe(args.url)
            data = load(key)
            print(f"silkpage: following “{data['title']}” ({len(data['items'])} items), key {key}")
            print(f"  read it at https://localhost:8450/feeds/{key}/")
        elif args.feed_command == "list":
            for s in subscriptions():
                data = load(s["key"]) or {}
                print(f"{s['key']}  {len(data.get('items', [])):4} items  {data.get('updated', '')[:10]:10}  "
                      f"{data.get('title', s['url'])}" + (f"  ({data['error']})" if data.get("error") else ""))
        elif args.feed_command == "refresh":
            for s in subscriptions():
                data = refresh(s["key"], force=True)
                print(f"{s['key']}  {data['title']}: " + (data["error"] or f"{len(data['items'])} items"))
        elif args.feed_command == "remove":
            url = url_of(args.key)
            unsubscribe(args.key)
            print(f"silkpage: no longer following {url}")
        else:
            for i in refresh(args.key)["items"][:20]:
                print(f"{i['date'][:10]:10}  {i['duration']:>8}  {i['title']}")
    except KeyError:
        print("silkpage: you do not follow a feed with that key; see: silkpage feed list")
        return 1
    except FeedError as exc:
        print(f"silkpage: {exc}")
        return 1
    return 0
