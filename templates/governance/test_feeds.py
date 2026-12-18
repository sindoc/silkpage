"""Tests for feeds.py. Run: python3 -m unittest test_feeds (from this folder). No network."""

import json
import os
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path
from unittest.mock import patch

import feeds

PODCAST = b"""<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd"
     xmlns:podcast="https://podcastindex.org/namespace/1.0" xmlns:dc="http://purl.org/dc/elements/1.1/">
<channel><title><![CDATA[The Diary]]></title><link>https://example.substack.com/podcast</link>
<description><![CDATA[About <b>data</b>.<br/><a href="https://example.substack.com">site</a>]]></description>
<itunes:image href="https://cdn.example/show.jpg"/>
<item><title>Older</title><guid>a</guid><pubDate>Mon, 05 Oct 2026 10:00:00 +0200</pubDate>
  <description>Plain</description><itunes:duration>59</itunes:duration></item>
<item><title><![CDATA[Newer &amp; better]]></title><link>https://example.substack.com/p/newer</link><guid>b</guid>
  <pubDate>Wed, 07 Oct 2026 19:26:24 GMT</pubDate><dc:creator>A and B</dc:creator>
  <description><![CDATA[<p>Hello <a target="_blank" href="/p/x?a=1&#38;b=2">there</a></p>]]></description>
  <enclosure url="https://cdn.example/e.mp3" length="45860300" type="audio/mpeg"/>
  <podcast:transcript url="https://cdn.example/e.vtt" type="text/vtt"/>
  <itunes:duration>2866</itunes:duration><itunes:image href="https://cdn.example/e.jpg"/></item>
<item><title>Again</title><guid>b</guid></item>
</channel></rss>"""

ATOM = b"""<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xml:lang="en">
  <title type="html">A &lt;em&gt;blog&lt;/em&gt;</title><subtitle>Notes</subtitle>
  <link href="https://blog.example/"/><link rel="self" href="https://blog.example/atom.xml"/>
  <id>urn:uuid:1</id><updated>2026-12-01T10:00:00Z</updated><icon>/icon.png</icon>
  <entry><title>XHTML</title><id>urn:uuid:2</id><link href="/2026/x"/>
    <updated>2026-12-01T10:00:00+01:00</updated><author><name>Sina</name></author>
    <content type="xhtml"><div xmlns="http://www.w3.org/1999/xhtml"><p>One <strong>two</strong></p></div></content></entry>
  <entry><title>Text</title><id>urn:uuid:3</id><published>2026-12-02T08:00:00Z</published>
    <summary>Line one &lt;not a tag&gt;

Second paragraph</summary>
    <link rel="enclosure" href="https://blog.example/a.ogg" type="audio/ogg"/></entry>
</feed>"""

HOSTILE = """<p onclick="steal()">Hi<script>alert(1)</script><style>p{}</style>
<a href="javascript:alert(1)">js</a><a href="data:text/html,x">data</a>
<img src="http://insecure.example/x.png"><img src="https://ok.example/y.png" onerror="x()">
<iframe src="https://evil.example"><p>inside</p></iframe><div><span>kept text</span></div>
<svg><a href="https://x">svg</a></svg>\x07<h1>Head</h1><b>bold<i>both</b> after</i></p>"""


class ParseTest(unittest.TestCase):
    def test_podcast(self):
        f = feeds.parse(PODCAST, "https://api.example/feed.rss")
        self.assertEqual((f["format"], f["title"], f["image"]), ("RSS 2.0", "The Diary", "https://cdn.example/show.jpg"))
        self.assertEqual([i["title"] for i in f["items"]], ["Newer & better", "Older"])     # sorted, deduplicated
        new, old = f["items"]
        self.assertEqual((new["date"], old["date"]), ("2026-10-07T19:26:24Z", "2026-10-05T08:00:00Z"))
        self.assertEqual((new["duration"], old["duration"]), ("47:46", "0:59"))
        self.assertEqual(new["audio"], {"url": "https://cdn.example/e.mp3", "type": "audio/mpeg", "length": "45860300"})
        self.assertEqual((new["author"], new["transcript"]), ("A and B", "https://cdn.example/e.vtt"))
        self.assertIn('href="https://example.substack.com/p/x?a=1&amp;b=2"', new["content"])
        self.assertNotIn("target", new["content"])
        self.assertEqual(new["summary"], "Hello there")
        self.assertEqual(feeds.item(base="", title="t", link="", guid="g", date="", author="",
                                    html="<p>One.</p><p>Two<br>three</p>")["summary"], "One. Two three")
        self.assertEqual(f["updated"], new["date"])

    def test_atom(self):
        f = feeds.parse(ATOM, "https://blog.example/atom.xml")
        self.assertEqual((f["format"], f["title"], f["link"], f["image"]),
                         ("Atom 1.0", "A blog", "https://blog.example/", "https://blog.example/icon.png"))
        text, xhtml = f["items"]
        self.assertEqual((xhtml["link"], xhtml["date"], xhtml["author"]),
                         ("https://blog.example/2026/x", "2026-12-01T09:00:00Z", "Sina"))
        self.assertEqual(xhtml["content"], "<content><p>One <strong>two</strong></p></content>")
        self.assertEqual(text["content"], "<content><p>Line one &lt;not a tag&gt;</p><p>Second paragraph</p></content>")
        self.assertEqual(text["audio"]["url"], "https://blog.example/a.ogg")

    def test_not_a_feed(self):
        for body in (b"<html><body/></html>", b"not xml", b'<!DOCTYPE r [<!ENTITY a "aaaa">]><rss>&a;</rss>'):
            with self.subTest(body=body[:20]), self.assertRaises(feeds.FeedError):
                feeds.parse(body, "https://x.example/")


class CleanTest(unittest.TestCase):
    def test_only_harmless_html_survives(self):
        out = feeds.clean(HOSTILE, "https://base.example/")
        for gone in ("onclick", "script", "alert", "style", "javascript", "data:", "insecure", "onerror",
                     "iframe", "inside", "svg", "\x07", "<div", "<span", "<b>", "<i>"):
            self.assertNotIn(gone, out)
        for kept in ('<img src="https://ok.example/y.png" alt="" loading="lazy" />', "kept text", "<h3>Head</h3>",
                     "<strong>bold<em>both</em></strong> after", ">js</a>"):
            self.assertIn(kept, out)
        ET.fromstring(out)                              # always well-formed

    def test_titles_are_plain(self):
        self.assertEqual(feeds.strip("A <b>bold</b>  &amp; <script>x</script>move"), "A bold & move")


class FollowTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        env = patch.dict(os.environ, {"SILKPAGE_STATE": tmp.name})
        env.start()
        self.addCleanup(env.stop)
        self.calls = []

    def fake(self, url, etag="", modified=""):
        self.calls.append((etag, modified))
        if etag:
            return 304, b"", {}
        return 200, PODCAST, {"ETag": '"v1"', "Last-Modified": ""}

    def test_follow_cache_and_conditional_fetch(self):
        with patch.object(feeds, "fetch", self.fake):
            key = feeds.subscribe(" https://api.example/feed.rss ")
            self.assertEqual(feeds.subscribe("https://api.example/feed.rss"), key)
            feeds.refresh(key)                          # fresh: no fetch
            self.assertEqual(len(self.calls), 1)
            data = feeds.refresh(key, force=True)
            self.assertEqual(self.calls[-1], ('"v1"', ""))
            self.assertEqual(len(data["items"]), 2)
        self.assertEqual(feeds.listing().find("feed").get("count"), "2")
        self.assertEqual(feeds.entry(data, data["items"][0]["key"]).get("audio"), "https://cdn.example/e.mp3")

    def test_failure_keeps_what_was_there(self):
        with patch.object(feeds, "fetch", self.fake):
            key = feeds.subscribe("https://api.example/feed.rss")
        with patch.object(feeds, "fetch", side_effect=feeds.FeedError("down")):
            data = feeds.refresh(key, force=True)
            self.assertEqual((data["error"], len(data["items"])), ("down", 2))
            with self.assertRaises(feeds.FeedError):
                feeds.subscribe("https://other.example/feed")
        self.assertEqual(len(feeds.subscriptions()), 1)

    def test_bad_addresses(self):
        for url in ("file:///etc/passwd", "ftp://x/feed", "feed.xml", "https://"):
            with self.subTest(url), self.assertRaises(feeds.FeedError):
                feeds.subscribe(url)

    def test_unfollow(self):
        with patch.object(feeds, "fetch", self.fake):
            key = feeds.subscribe("https://api.example/feed.rss")
        feeds.unsubscribe(key)
        self.assertEqual((feeds.subscriptions(), feeds.load(key)), ([], None))


if __name__ == "__main__":
    unittest.main()
