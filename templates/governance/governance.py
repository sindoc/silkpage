"""silkpage serve | render | request | message: the document side of the Decision Hub.

The site is www/decision-hub: layout.xml gives the pages and the navigation,
governance.xsl turns them, and what singine answers, into HTML. SilkPage holds
one certificate, issued by `singine up`, and keeps its own inbox. It can ask
singine for a mandate or a watermark, and singine may refuse.

Messages are handled by singine's message.py, the reference implementation of
the standard, loaded from the path in singine's session.json.

Run through bin/silkpage. Standard library, openssl and xsltproc only.
"""

import argparse
import hmac
import html
import importlib.util
import json
import os
import re
import secrets
import shlex
import shutil
import ssl
import subprocess
import sys
import urllib.parse
import xml.etree.ElementTree as ET
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import feeds

HERE = Path(__file__).resolve().parent
HOME = HERE.parent.parent
SITE = HOME / "www/decision-hub/src/xml/en"
STATE = Path(os.environ.get("SINGINE_GOVERNANCE", Path.home() / ".singine" / "governance"))
ASSETS = {
    "/tokens.css": (HOME / "core/src/css/lutino/tokens.css", "text/css"),
    "/governance.css": (HERE / "governance.css", "text/css"),
    "/people.css": (HERE / "people.css", "text/css"),
    "/governance.js": (HERE / "governance.js", "text/javascript"),
}
SHOWN = 200_000          # characters of a payload shown on its page
ME = "silkpage"


class SingineDown(Exception):
    pass


def connect():
    """(singine's session, the message module); exits when singine has never prepared this machine."""
    try:
        session = json.loads((STATE / "session.json").read_text())
        spec = importlib.util.spec_from_file_location("hub_message", session["message"])
    except (OSError, ValueError, KeyError):
        sys.exit("silkpage: singine has not prepared this machine yet; run: singine up && silkpage serve")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return session, module


# ── documents ────────────────────────────────────────────────────────────────

def render(xml: bytes) -> bytes:
    r = subprocess.run(["xsltproc", "--nonet", "--novalid", str(HERE / "governance.xsl"), "-"],
                       input=xml, capture_output=True)
    if r.returncode != 0:
        raise RuntimeError("xsltproc: " + r.stderr.decode(errors="replace").strip()[-400:])
    return r.stdout


def standalone(page: bytes) -> bytes:
    """The same page with its styles inside it, so the file can be moved or sent."""
    css = "\n".join(ASSETS[a][0].read_text(encoding="utf-8") for a in ASSETS if a.endswith(".css"))
    text = re.sub(r'<link rel="stylesheet"[^>]*>|<script src=[^>]*></script>', "", page.decode("utf-8"))
    return text.replace("</head>", f"<style>\n{css}\n</style></head>", 1).encode("utf-8")


def request(topic: str, action: str) -> bytes:
    return ET.tostring(ET.Element("request", topic=topic, action=action), encoding="utf-8") + b"\n"


def element(tag: str, text: str = "", **attributes) -> ET.Element:
    """XML cannot hold control characters, and a payload may."""
    def clean(s):
        return re.sub("[^\t\n\r\u0020-\ud7ff\ue000-\ufffd\U00010000-\U0010ffff]", "\ufffd", s)
    e = ET.Element(tag, {k: clean(v) for k, v in attributes.items()})
    e.text = clean(text)
    return e


def page(name: str) -> ET.Element:
    """A <webpage>, with its <?hub …?> marks."""
    return ET.parse(SITE / name, ET.XMLParser(target=ET.TreeBuilder(insert_pis=True))).getroot()


def layout():
    """The site's title and its pages, {path: page file}, in the order of layout.xml."""
    root = ET.parse(SITE / "layout.xml").getroot()
    title = next((c.get("value") for c in root.iter("config") if c.get("param") == "title"), "")
    pages = {}

    def walk(entry, path):
        pages[path] = entry.get("page")
        for child in entry.findall("tocentry"):
            walk(child, f"{path}{child.get('dir')}/")

    walk(root.find("toc"), "/")
    return title, pages


def directory(mark: str) -> dict:
    """What <?hub directory worked=Collibra?> asks singine: everyone who fits, on one page."""
    return {**dict(x.split("=", 1) for x in shlex.split(mark)[1:] if "=" in x), "all": "yes"}


def marks_of(source: ET.Element) -> set:
    return {(e.text or "").partition(" ")[2].strip() for e in source.iter(ET.PI)}


def companies() -> list:
    """The companies that have a directory of who worked there."""
    asked = [directory(mark).get("worked") for name in layout()[1].values() for mark in sorted(marks_of(page(name)))
             if mark.startswith("directory")]
    return list(dict.fromkeys(c for c in asked if c))


def documents(root: Path) -> ET.Element:
    """The HTML documents one level into the served directory."""
    found = ET.Element("documents")
    for file in [root / "index.html", *sorted(root.glob("*/index.html"))]:
        if not file.is_file() or file.parent.name.startswith("."):
            continue
        head = file.read_bytes()[:4096].decode("utf-8", errors="replace")
        title = re.search(r"<title[^>]*>(.*?)</title>", head, re.S | re.I)
        found.append(element("document", html.unescape(title.group(1)).strip() if title else file.parent.name,
                             href="/site/" + urllib.parse.quote(file.relative_to(root).as_posix())))
    return found


# ── content server ───────────────────────────────────────────────────────────

class Handler(SimpleHTTPRequestHandler):
    server_version = "silkpage"

    def _send(self, code: int, body: bytes, kind: str = "text/html; charset=utf-8", **headers) -> None:
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        for name, value in headers.items():
            self.send_header(name.replace("_", "-"), value)
        self.end_headers()
        self.wfile.write(body)

    def _json(self, code: int, value) -> None:
        self._send(code, json.dumps(value, ensure_ascii=False).encode(), "application/json; charset=utf-8")

    def _see(self, path: str) -> None:
        self._send(303, b"", Location=path)

    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        if self.path.startswith("/site/"):
            # served documents run in their own origin, so their scripts cannot press the hub's buttons
            self.send_header("Content-Security-Policy",
                             "sandbox allow-scripts allow-popups allow-downloads "
                             "allow-top-navigation-by-user-activation")
        else:
            self.send_header("Content-Security-Policy",
                             "default-src 'none'; style-src 'self'; script-src 'self'; "
                             "img-src 'self' https:; media-src https:; "
                             "form-action 'self'; frame-ancestors 'none'; base-uri 'none'")
        super().end_headers()

    # who may ask for what
    def _host_is_ours(self) -> bool:
        port = self.server.server_port                  # blocks DNS rebinding
        return self.headers.get("Host", "") in (f"localhost:{port}", f"127.0.0.1:{port}")

    def _from_our_page(self) -> bool:
        return self.headers.get("Origin") == f"https://{self.headers.get('Host')}"

    def _has_token(self) -> bool:
        given = self.headers.get("Authorization", "").encode()
        return hmac.compare_digest(given, b"Bearer " + self.server.token.encode())

    # pages
    def _page(self, code: int, *parts: ET.Element, path: str = "") -> None:
        """One HTML page: the navigation from layout.xml around `parts`."""
        title, pages = layout()
        hub = ET.Element("hub")
        nav = ET.SubElement(hub, "nav", title=title)
        unread = sum(m["state"] == "new" for m in self.server.m.listing(ME))
        entries = {}
        for where, name in pages.items():               # a page below another goes under it
            above = entries.get(where[:where.rstrip("/").rfind("/") + 1]) if where.count("/") > 2 else None
            entry = ET.SubElement(nav if above is None else above, "entry", href=where,
                                  count=str(unread if name == "inbox.xml" else 0))
            entries[where] = entry
            entry.set("title", page(name).findtext("head/title"))
            if where == path:
                entry.set("current", "yes")
            elif where != "/" and path.startswith(where):
                entry.set("current", "within")
        hub.extend(parts)
        self._send(code, render(ET.tostring(hub, encoding="utf-8")))

    def _ask(self, path: str, body: bytes = None, kind: str = "application/xml"):
        """(status, xml) from singine; the exact bytes stay in self.answer."""
        try:
            status, self.answer = self.server.m.call(ME, self.server.session["url"] + path, body, kind)
        except OSError as exc:
            raise SingineDown(str(exc))
        return status, ET.fromstring(self.answer)

    def _guard(self, work) -> None:
        self.close_connection = True
        if not self._host_is_ours():
            return self._send(403, b"Forbidden", "text/plain")
        m = self.server.m
        api = self._wants_json()
        try:
            work()
        except m.Refused as no:
            self._json(403, {"error": str(no)}) if api else self._page(403, element("refusal", str(no)))
        except m.Undelivered as exc:
            self._json(202, {"waiting": str(exc)}) if api else self._page(202, element("waiting", str(exc)))
        except SingineDown:
            self._page(502, element("down"))
        except feeds.FeedError as exc:
            self._page(502, element("error", str(exc)))
        except (RuntimeError, ET.ParseError, OSError) as exc:
            print(f"{type(exc).__name__}: {exc}", file=sys.stderr)
            if api:
                return self._json(500, {"error": str(exc)})
            self._send(500, b"SilkPage could not prepare this page; see the terminal.", "text/plain")

    def _wants_json(self) -> bool:
        return self.path in ("/inbox", "/outbox") and self.command == "POST" \
            or "application/json" in self.headers.get("Accept", "")

    def do_GET(self) -> None:
        self._guard(self._get)

    def do_HEAD(self) -> None:
        self._send(405, b"", "text/plain")

    def do_POST(self) -> None:
        self._guard(self._post)

    def _get(self) -> None:
        path, m = urllib.parse.urlsplit(self.path).path, self.server.m
        message = re.fullmatch(r"/inbox/([0-9a-f]{16})(/data)?", path)
        if self._wants_json() and path.rstrip("/") == "/inbox":
            return self._json(200, m.listing(ME))
        if message and message.group(2):
            found = m.payload(m.load(ME, message.group(1))[0])
            return self._send(200, found, "application/octet-stream",
                              Content_Disposition=f'attachment; filename="{message.group(1)}"')
        if message and self._wants_json():
            return self._json(200, m.load(ME, message.group(1))[0])
        if message:
            return self._message(message.group(1))
        if path in ASSETS:
            file, kind = ASSETS[path]
            return self._send(200, file.read_bytes(), f"{kind}; charset=utf-8")
        if re.fullmatch(r"/results/[0-9a-f]{16}", path):
            return self._page(*self._ask(path))
        if path.startswith("/site/"):
            return super().do_GET()
        kafka = re.fullmatch(r"/kafka/([A-Za-z0-9._-]{1,249})(/(?:(\d{1,9})/(\d{1,18})/(value)?)?)?", path)
        if kafka and kafka.group(1) not in (".", ".."):
            if not kafka.group(2):
                return self._see(path + "/")
            return self._kafka(kafka.group(1), kafka.group(3), kafka.group(4), kafka.group(5))
        person = re.fullmatch(r"/people/([0-9a-f]{16})(/?)", path)
        if person:
            return self._person(person.group(1)) if person.group(2) else self._see(path + "/")
        feed = re.fullmatch(r"/feeds/([0-9a-f]{16})(?:/([0-9a-f]{16}))?(/?)", path)
        if feed:
            return self._feed(*feed.groups())
        topic = re.fullmatch(r"/topics/([0-9a-f]{16})(/?)", path)
        if topic:
            return self._topic(topic.group(1)) if topic.group(2) else self._see(path + "/")

        pages = layout()[1]
        if path not in pages and path + "/" in pages:
            return self._see(path + "/")
        if path not in pages:
            return self._page(404, element("error", "There is no page here."))
        source, code = page(pages[path]), 200
        parts = [source]
        marks = marks_of(source)
        desk = None
        if marks & {"topics", "results", "sources", "done"}:
            try:
                desk = self._ask("/desk")[1]
                parts.append(desk)
            except SingineDown:
                code = 502
                parts.append(element("down"))
        if "sources" in marks:
            known = {t.get("sourceref") for t in desk.iter("topic")} if desk is not None else set()
            parts.append(feeds.candidates(known))
        if "inbox" in marks:
            inbox = ET.Element("inbox")
            inbox.extend(element("message", **x) for x in m.listing(ME))
            parts.append(inbox)
        if "documents" in marks:
            parts.append(documents(self.server.site))
        if "feeds" in marks:
            parts.append(feeds.listing())
        listed = next((x for x in sorted(marks) if x in ("people", "dataset") or x.startswith("directory")), None)
        if listed:
            asked = urllib.parse.parse_qs(urllib.parse.urlsplit(self.path).query)
            query = {**{k: v[0] for k, v in asked.items() if k == "sort"}, **directory(listed)} \
                if listed.startswith("directory") else \
                {k: v[0] for k, v in asked.items() if listed == "people" and k != "all"}
            try:
                status, found = self._ask("/people" + ("/dataset" if listed == "dataset" else "")
                                          + (f"?{urllib.parse.urlencode(query)}" if query else ""))
                if status != 200:
                    return self._page(status, found, path=path)
                parts.append(found)
            except SingineDown:
                code = 502
                parts.append(element("down"))
        if "kafka" in marks:
            try:
                parts.append(self._ask("/kafka")[1])
            except SingineDown:
                code = 502
                parts.append(element("down"))
        self._page(code, *parts, path=path)

    def _kafka(self, topic: str, partition: str, offset: str, value: str) -> None:
        """What singine reads on Kafka: a topic's records, one record, or its value."""
        where = f"/kafka/{topic}"
        if partition is None:
            asked = urllib.parse.parse_qs(urllib.parse.urlsplit(self.path).query)
            query = urllib.parse.urlencode({k: v[0] for k, v in asked.items()
                                            if k in ("partition", "offset", "limit") and v[0].isdigit()})
            return self._page(*self._ask(where + (f"?{query}" if query else "")), path="/kafka/")
        where += f"/{partition}/{offset}"
        if value:
            try:
                status, data = self.server.m.call(ME, self.server.session["url"] + where + "/value")
            except OSError as exc:
                raise SingineDown(str(exc))
            if status != 200:
                return self._page(status, ET.fromstring(data), path="/kafka/")
            return self._send(200, data, "application/octet-stream",
                              Content_Disposition=f'attachment; filename="{topic}-{partition}-{offset}"')
        status, found = self._ask(where)
        parts = [found, self._ask("/desk")[1]] if status == 200 else [found]   # the desk: live topics
        self._page(status, *parts, path="/kafka/")

    def _forward(self, form: dict) -> None:
        """Ask singine to send a Kafka record to this inbox as a decision request."""
        m = self.server.m
        if not all(form.get(k, "").isdigit() for k in ("partition", "offset")):
            raise m.Refused("That is not a Kafka record.")
        ask = {"topic": form.get("topic", ""), "partition": int(form["partition"]), "offset": int(form["offset"]),
               "about": form.get("about", ""), "to": ME}
        try:
            status, answer = m.call(ME, self.server.session["url"] + "/kafka/forward", json.dumps(ask).encode(),
                                    "application/json")
        except OSError as exc:
            raise SingineDown(str(exc))
        if status == 201:
            return self._see("/inbox/")
        raise m.Refused(json.loads(answer).get("error", answer.decode(errors="replace")))

    def _feed(self, key: str, item: str, slash: str) -> None:
        if not slash:
            return self._see(self.path + "/")
        try:
            data = feeds.refresh(key)
            shown = feeds.entry(data, item) if item else feeds.page(data)
        except KeyError:
            return self._page(404, element("error", "There is no such feed or item here."), path="/feeds/")
        parts = [shown]
        if item:                                        # the topics, to make one of this item
            try:
                parts.append(self._ask("/desk")[1])
            except SingineDown:
                pass
        self._page(200, *parts, path="/feeds/")

    def _person(self, key: str) -> None:
        status, found = self._ask(f"/people/{key}?" + urllib.parse.urlencode({"worked": ",".join(companies())}))
        self._page(status, *([found, self._ask("/desk")[1]] if status == 200 else [found]), path="/people/")

    def _topic(self, tid: str) -> None:
        status, found = self._ask(f"/topics/{tid}")
        parts = [found]
        if status == 200:
            inbox = ET.Element("inbox")
            inbox.extend(element("message", **x) for x in self.server.m.listing(ME))
            parts += [self._ask("/desk")[1], inbox]
        self._page(status, *parts, path="/")

    def _change(self, where: str, ask: dict) -> None:
        """Ask singine to change a topic; show it, or why singine refused."""
        status, topic = self._ask(where, json.dumps(ask).encode(), "application/json")
        if status != 201:
            return self._page(status, topic, path="/")
        self._see(f"/topics/{topic.get('id')}/")

    def _message(self, key: str) -> None:
        m = self.server.m
        message, state = m.load(ME, key)
        mark = m.claims(message["watermark"])
        facts = {**m.summary(ME, message, state), "mandate": mark["topic"]["mandate"],
                 "strength": mark["topic"]["strength"], "authority": mark["authority"]}
        if "asset" in mark:
            facts.update(asset=mark["asset"]["name"], assetstatus=mark["asset"]["status"])
        if re.fullmatch(r"[A-Za-z0-9._-]{1,249}/\d{1,9}/\d{1,18}", message.get("kafkarecord", "")):
            facts["kafka"] = message["kafkarecord"]
        if message["type"] == m.REQUESTED and state == "new":
            facts["decide"] = "yes"
        else:
            m.mark_read(ME, key)
        shown = element("message", **facts)
        kind = message["datacontenttype"].split(";")[0]
        if m.is_text(kind) or kind.endswith("json"):
            shown.append(element("payload", m.payload(message).decode("utf-8", "replace")[:SHOWN]))
        self._page(200, shown)

    def _body(self, limit: int) -> bytes:
        length = self.headers.get("Content-Length", "")
        if not length.isdigit() or int(length) > limit:
            raise self.server.m.Refused("The request is missing or too large.")
        return self.rfile.read(int(length))

    def _post(self) -> None:
        m = self.server.m
        if self.path == "/inbox":                       # the message proves itself; no certificate needed
            if self.headers.get_content_type() != m.MEDIA_TYPE:
                raise m.Refused(f"Send messages as {m.MEDIA_TYPE}.")
            return self._json(201, m.receive(ME, self._body(m.MAX_MESSAGE)))
        if self.path == "/outbox":
            if not self._has_token():
                raise m.Refused("Sending as silkpage needs the token in its state folder.")
            return self._json(201, self.server.send(m.parse(self._body(m.MAX_MESSAGE))))
        if not self._from_our_page():
            return self._send(403, b"Forbidden", "text/plain")
        form = {k: v[0] for k, v in urllib.parse.parse_qs(self._body(4096).decode("utf-8", "replace")).items()}
        decision = re.fullmatch(r"/inbox/([0-9a-f]{16})/decision", self.path)
        if decision:
            return self._decide(decision.group(1), form.get("decision", ""))
        if self.path == "/kafka/forward":
            return self._forward(form)
        if self.path == "/topics":
            ask = {k: form.get(k, "") for k in ("title", "stream", "mandate", "recurrence")}
            if form.get("kind"):
                ask["source"] = {k: form.get(n, "") for k, n in (("kind", "kind"), ("ref", "ref"), ("href", "href"),
                                                               ("label", "label"))}
            return self._change("/topics", ask)
        change = re.fullmatch(r"/topics/([0-9a-f]{16})/(note|done)", self.path)
        if change:
            ask = {"note": form.get("note", "")}
            if change.group(2) == "note":
                ask["next"] = form.get("next", "")
            return self._change(self.path, ask)
        if self.path == "/people":                      # same person or not; worked at a company or not
            ask = {k: form.get(k, "") for k in (("id", "company") if "company" in form else ("left", "right"))}
            ask["verdict"] = form.get("verdict", "")
            status, found = self._ask("/people", json.dumps(ask).encode(), "application/json")
            if status != 201:
                return self._page(status, found, path="/people/")
            back = form.get("back", "")
            ours = re.sub(r"\?sort=[a-z]+\Z", "", back) in layout()[1]
            return self._see(back if ours else f"/people/{found.find('person').get('id')}/")
        if self.path == "/sources/dismiss":
            feeds.dismiss(form.get("ref", ""))
            return self._see("/sources/")
        if self.path == "/feeds":
            return self._see(f"/feeds/{feeds.subscribe(form.get('url', ''))}/")
        feed = re.fullmatch(r"/feeds/([0-9a-f]{16})/(refresh|remove)", self.path)
        if feed and feed.group(1) in {s["key"] for s in feeds.subscriptions()}:
            if feed.group(2) == "remove":
                feeds.unsubscribe(feed.group(1))
                return self._see("/feeds/")
            feeds.refresh(feed.group(1), force=True)
            return self._see(f"/feeds/{feed.group(1)}/")
        if self.path != "/act":
            return self._page(404, element("error", "There is no page here."))
        code, mandate = self._ask("/mandates", request(form.get("topic", ""), form.get("action", "")))
        if code != 201:
            return self._page(code, mandate)
        code, result = self._ask("/actions", self.answer)
        if code != 201:
            return self._page(code, result)
        self._see("/results/" + mandate.get("id"))

    def _decide(self, key: str, decision: str) -> None:
        m = self.server.m
        message, state = m.load(ME, key)
        if decision not in m.DECISIONS or message["type"] != m.REQUESTED:
            raise m.Refused("That is not a decision this message asks for.")
        if state != "new":
            raise m.Refused("This request has already been decided.")
        try:
            answer = m.pack(ME, message["source"][len(m.PARTY):], m.MADE, message["subject"],
                            json.dumps({"decision": decision}).encode(), "application/json",
                            self.server.watermark, message["id"])
        except m.Unreachable as exc:                    # no watermark, so no decision yet
            raise SingineDown(str(exc))
        m.mark_read(ME, key)
        m.record(ME, "decision", key=key, decision=decision)
        m.send(answer)
        self._see("/inbox/")

    # static files under /site/
    def translate_path(self, path: str) -> str:
        root = self.server.site
        relative = urllib.parse.unquote(urllib.parse.urlsplit(path).path)[len("/site/"):]
        target = (root / relative.lstrip("/")).resolve()
        inside = target == root or root in target.parents
        hidden = any(part.startswith(".") for part in target.relative_to(root).parts) if inside else True
        return str(root / "no-such-file" if hidden else target) + ("/" if path.endswith("/") else "")

    def list_directory(self, path):
        self.send_error(404)


class Server(ThreadingHTTPServer):
    daemon_threads = True

    def __init__(self, port: int, session: dict, m, site: Path):
        super().__init__(("127.0.0.1", port), Handler)
        self.session, self.m, self.site = session, m, site
        self.watermark = m.remote_watermark(ME, session["url"])
        feeds.LOCAL = lambda path: m.call(ME, session["url"] + path)    # feeds singine makes
        self.tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        self.tls.load_cert_chain(str(m.tls() / ME / "cert.pem"), str(m.tls() / ME / "key.pem"))
        # no client certificates here: asking for one stalls Chrome, so /outbox takes a token
        self.token = token(m.home(ME) / "token")

    def send(self, ask: dict) -> dict:
        """POST /outbox: {to, topic, type?, contenttype?, data or data_base64, correlation?, asset?}."""
        m = self.m
        if not all(isinstance(v, str) for v in ask.values()):
            raise m.Refused("Every field must be text.")
        return m.send(m.pack(ME, ask.get("to", ""), ask.get("type", m.REQUESTED), ask.get("topic", ""),
                             m.payload(ask), ask.get("contenttype", "text/plain"), self.watermark,
                             ask.get("correlation"), ask.get("asset")))

    def finish_request(self, sock, client_address):
        sock.settimeout(30)
        with self.tls.wrap_socket(sock, server_side=True) as secure:
            super().finish_request(secure, client_address)

    def handle_error(self, sock, client_address):
        error = sys.exc_info()[1]
        if not isinstance(error, (ssl.SSLError, ConnectionError, TimeoutError)):
            super().handle_error(sock, client_address)


def token(path: Path) -> str:
    """The secret that lets a program on this machine send as silkpage; made once."""
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as f:
            f.write(secrets.token_urlsafe(32) + "\n")
    except FileExistsError:
        pass
    return path.read_text().strip()


# ── commands ─────────────────────────────────────────────────────────────────

def serve(args) -> int:
    session, m = connect()
    site = Path("." if args.dir == "this" else args.dir or HOME / "dist").resolve()
    if args.dir and not site.is_dir():
        sys.exit(f"silkpage: {site} is not a directory")
    try:
        server = Server(args.port, session, m, site)
    except OSError as exc:
        sys.exit(f"silkpage: cannot serve on port {args.port}: {exc}")
    address = json.dumps({"url": f"https://localhost:{args.port}/inbox"}).encode()
    try:
        status, answer = m.call(ME, session["url"] + "/address", address, "application/json")
    except OSError as exc:
        sys.exit(f"silkpage: singine is not answering ({exc}); run: singine up && silkpage serve")
    if status != 201:
        sys.exit(f"silkpage: singine refused: {m.reason(answer)}")
    m.retry(ME)
    print(f"silkpage serve\n  Decision Hub  https://localhost:{args.port}/\n  documents     {site}\n"
          f"  singine       {session['url']}", flush=True)
    if shutil.which("security") and subprocess.run(
            ["security", "verify-cert", "-c", str(m.tls() / ME / "cert.pem"), "-p", "ssl", "-s", "localhost"],
            capture_output=True).returncode != 0:
        print("\n  Your browser will warn about the certificate until you trust the root, once.\n"
              "  The command is in: singine cert root", flush=True)
    print("\n  Ctrl-C stops silkpage; singine down stops singine.", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print()
    return 0


def main() -> int:
    p = argparse.ArgumentParser(prog="silkpage")
    sub = p.add_subparsers(dest="command", required=True)
    s = sub.add_parser("serve")
    s.add_argument("dir", nargs="?", help="documents to publish under /site/ ('this': the current directory)")
    s.add_argument("--port", type=int, default=8450)
    s = sub.add_parser("request")
    s.add_argument("topic", help="topic id, from: singine topics")
    s.add_argument("action")
    sub.add_parser("render")
    feeds.add_feed_parser(sub)
    if sys.argv[1:2] == ["message"]:
        session, m = connect()
        m.add_message_parser(sub, ME, m.remote_watermark(ME, session["url"]))
        args = p.parse_args()
        return args.func(args)
    args = p.parse_args()
    if args.command == "feed":
        if (STATE / "session.json").exists():
            session, m = connect()
            feeds.LOCAL = lambda path: m.call(ME, session["url"] + path)
        return args.func(args)
    if args.command == "serve":
        return serve(args)
    if args.command == "request":
        sys.stdout.buffer.write(request(args.topic, args.action))
        return 0
    xml = sys.stdin.buffer.read()
    if not xml.strip():
        sys.exit("silkpage: nothing to render on standard input")
    try:
        sys.stdout.buffer.write(standalone(render(xml)))
    except RuntimeError as exc:
        sys.exit(f"silkpage: {exc}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
