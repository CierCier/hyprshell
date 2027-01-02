#!/usr/bin/env python3
"""Find the lyrics of what is playing: lyrics.py '{"title":…,"artist":…,"album":…,"length":seconds,"url":…,"cider":track-id}'

Every player with MPRIS works, because only its title, artist and length are needed. In order:
  1. a .lrc file beside a local song
  2. Cider: the exact Apple Music recording, word by word, over Cider's own local API
  3. LRCLIB, an open database
  4. NetEase Cloud Music, which knows many Asian releases LRCLIB lacks
Prints {"found", "synced", "source", "lines": [{"t", "end", "text", "words": [{"t", "end", "text"}]}]}.
"offline": true means it is worth trying again. Answers are kept in ~/.cache/rhine/lyrics.
"""
import hashlib
import json
import os
import re
import sys
import time
import unicodedata
import xml.etree.ElementTree as ET
from difflib import SequenceMatcher
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import unquote, urlencode, urlparse
from urllib.request import HTTPRedirectHandler, Request, build_opener, urlopen

CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "rhine/lyrics"
MISS = 3 * 24 * 3600
STAMP = re.compile(r"\[(\d+):(\d+(?:[.:]\d+)?)\]")
WORD = re.compile(r"<(\d+):(\d+(?:\.\d+)?)>")
NOISE = re.compile(r"\s*[(\[【][^)\]】]*\b(official|lyrics?|audio|video|visuali[sz]er|hd|hq|4k|mv|m/v|remaster(ed)?|explicit|full)\b[^)\]】]*[)\]】]", re.I)
GUEST = re.compile(r"\s*[(\[]?\b(feat|ft|featuring)\b\.?.*$", re.I)
CREDIT = re.compile(r"^\s*(作词|作曲|编曲|制作人|混音|母带|作詞|編曲|lyrics by|composed by|produced by|arranged by)\s*[::]", re.I)


def fetch(url, headers=None, timeout=8):
    with urlopen(Request(url, headers={"User-Agent": "rhine-lyrics", **(headers or {})}), timeout=timeout) as answer:
        return json.load(answer)


def folded(text):
    return re.sub(r"[\W_]+", " ", unicodedata.normalize("NFKC", text or "").casefold()).strip()


def alike(a, b):
    a, b = folded(a), folded(b)
    if not a or not b:
        return 0
    return 1 if a == b else max(0.85 if (a in b or b in a) else 0, SequenceMatcher(None, a, b).ratio())


def tidy(song):
    """Players that are really browsers put the channel in the artist and everything else in the title."""
    title = NOISE.sub("", song.get("title") or "").strip()
    artist = re.sub(r"\s*-\s*Topic$|VEVO$", "", song.get("artist") or "").strip()
    host = urlparse(song.get("url") or "").hostname or ""
    topic = (song.get("artist") or "").endswith("- Topic")
    sure = True
    if re.search(r"(^|\.)(youtube\.com|youtu\.be)$", host) and not topic or not artist:
        title = title.split("|")[0].strip()
        parts = re.split(r"\s+[-–—]\s+", title, maxsplit=1)
        if len(parts) == 2:
            artist, title = parts
        else:
            sure = False
    title = GUEST.sub("", title).strip(" \"“”")
    first = re.split(r"\s*(?:,|;|&| x | feat\.? | ft\.? )\s*", artist, maxsplit=1, flags=re.I)[0]
    return title, first, sure


def score(song, title, artist, length):
    """How likely a search result is this recording. None when it is not."""
    named = alike(song["title"], title)
    by = max([alike(song["artist"], a) for a in re.split(r"[,;/&]", artist)] + [alike(song["artist"], artist)])
    off = abs(length - song["length"]) if length and song["length"] else None
    if named < 0.7 or (song["sure"] and by < 0.6) or (off is not None and off > (8 if song["sure"] else 4)) or (not song["sure"] and off is None):
        return None
    return named * 2 + by - (off or 0) * 0.08


def lrc(text):
    lines = []
    for raw in (text or "").splitlines():
        stamps = STAMP.findall(raw)
        body = STAMP.sub("", raw).strip()
        if not stamps or CREDIT.match(body):
            continue
        words, marks = [], list(WORD.finditer(body))
        for mark, after in zip(marks, [*marks[1:], None]):
            piece = body[mark.end():after.start() if after else None]
            at = int(mark[1]) * 60 + float(mark[2])
            if piece:
                words.append({"t": at, "end": int(after[1]) * 60 + float(after[2]) if after else at + 0.6, "text": piece})
        for minutes, seconds in stamps:
            lines.append({"t": int(minutes) * 60 + float(seconds.replace(":", ".")), "text": WORD.sub("", body).strip(), "words": words if len(stamps) == 1 else []})
    return sorted(lines, key=lambda line: line["t"])


def made(source, synced, plain=""):
    if synced:
        return {"found": True, "synced": True, "source": source, "lines": synced}
    lines = [{"t": -1, "text": line.strip(), "words": []} for line in (plain or "").splitlines()]
    return {"found": True, "synced": False, "source": source, "lines": lines} if any(l["text"] for l in lines) else None


def beside(song):
    url = urlparse(song.get("url") or "")
    if url.scheme == "file":
        file = Path(unquote(url.path)).with_suffix(".lrc")
        if file.is_file():
            text = file.read_text(errors="replace")
            return made("file", lrc(text), text)


class Stay(HTTPRedirectHandler):
    def redirect_request(self, *_):     # the account headers must not follow a redirect
        return None


def cider(song):
    """Credentials stay in this process. Cider checks CIDER_API_TOKEN_FILE's token if its API asks for one."""
    if not song.get("cider"):
        return None

    def ask(url, headers):
        with build_opener(Stay).open(Request(url, headers=headers), timeout=5) as answer:
            return json.load(answer)

    try:
        file = os.environ.get("CIDER_API_TOKEN_FILE")
        mine = {"apptoken": Path(file).read_text().strip()} if file else {}
        api = f"http://127.0.0.1:{int(os.environ.get('CIDER_PORT', '10767'))}/api"
        now = ask(api + "/v1/playback/now-playing", mine)["info"]
        ids = now["playParams"]
        if folded(now["name"]) != folded(song["title"]):
            return None
        ident = str(ids.get("catalogId") or ids.get("reportingId") or ids.get("id"))
        account = ask(api + "/v2/client/tokens", mine)["data"]
        if not ident.isdigit() or not re.fullmatch("[a-z]{2}", account["storefront"]):
            return None
        headers = {"Authorization": "Bearer " + account["developerToken"], "Music-User-Token": account["userToken"], "Origin": "https://music.apple.com"}
        for form in ("syllable-lyrics", "lyrics"):
            try:
                data = ask(f"https://amp-api.music.apple.com/v1/catalog/{account['storefront']}/songs/{ident}/{form}", headers)["data"]
                if data and (lines := ttml(data[0]["attributes"]["ttml"])):
                    return made("cider", lines)
            except HTTPError as error:
                if error.code not in (400, 404):
                    return None
    except (OSError, ValueError, KeyError, IndexError, TypeError, ET.ParseError):
        return None     # closed, or its API is switched off


def clock(value):
    if not value:
        return None
    if value.endswith("s"):
        return float(value[:-2]) / 1000 if value.endswith("ms") else float(value[:-1])
    total = 0
    for part in value.split(":"):
        total = total * 60 + float(part)
    return total


def ttml(text):
    ns, lines = "{http://www.w3.org/ns/ttml}", []
    for p in ET.fromstring(text).iter(ns + "p"):
        words = []
        for span in p.iter(ns + "span"):
            begin, end = clock(span.get("begin")), clock(span.get("end"))
            if begin is not None and end and span.text and not span.findall(ns + "span"):
                words.append({"t": begin, "end": end, "text": span.text + (" " if (span.tail or "").isspace() else "")})
        begin = clock(p.get("begin")) if p.get("begin") else words[0]["t"] if words else None
        body = re.sub(r"\s+", " ", "".join(p.itertext())).strip()
        if begin is not None:
            lines.append({"t": begin, "end": clock(p.get("end")), "text": body, "words": words})
    return sorted(lines, key=lambda line: line["t"])


def lrclib(song):
    seen = []
    if song["sure"] and song["length"]:
        try:
            seen.append(fetch("https://lrclib.net/api/get?" + urlencode({"artist_name": song["artist"], "track_name": song["title"], "album_name": song.get("album") or "", "duration": round(song["length"])})))
        except HTTPError as error:
            if error.code != 404:
                raise
    if not (seen and seen[0].get("syncedLyrics")):
        seen += fetch("https://lrclib.net/api/search?" + urlencode({"track_name": song["title"], "artist_name": song["artist"]} if song["sure"] else {"q": song["title"]}))
    best, top = None, -99
    for entry in seen:
        fit = score(song, entry.get("trackName") or "", entry.get("artistName") or "", entry.get("duration") or 0)
        if fit is not None and (entry.get("syncedLyrics") or entry.get("plainLyrics")) and (fit := fit + (1 if entry.get("syncedLyrics") else 0)) > top:
            best, top = entry, fit
    return made("lrclib", lrc(best.get("syncedLyrics")), best.get("plainLyrics")) if best else None


def netease(song):
    headers = {"Referer": "https://music.163.com/", "User-Agent": "Mozilla/5.0"}
    found = fetch("https://music.163.com/api/search/get?" + urlencode({"s": f"{song['title']} {song['artist'] if song['sure'] else ''}".strip(), "type": 1, "limit": 12}), headers)
    fits = [(score(song, s["name"], "/".join(a["name"] for a in s["artists"]), s["duration"] / 1000), s["id"]) for s in (found.get("result") or {}).get("songs") or []]
    fits = sorted((f for f in fits if f[0] is not None), reverse=True)
    for _, ident in fits[:2]:
        text = (fetch(f"https://music.163.com/api/song/lyric?id={ident}&lv=1&tv=-1", headers).get("lrc") or {}).get("lyric") or ""
        if len(lines := lrc(text)) > 2:
            return made("netease", lines)


def find(song):
    song["length"] = float(song.get("length") or 0)
    if answer := beside(song) or cider(song):
        return answer
    raw = [song.get(k) or "" for k in ("title", "artist", "album")]
    song["title"], song["artist"], song["sure"] = tidy(song)
    if not song["title"]:
        return {"found": False}
    kept = CACHE / (hashlib.sha1("\n".join([*raw, str(round(song["length"]))]).encode()).hexdigest() + ".json")
    try:
        answer = json.loads(kept.read_text())
        if answer["found"] or time.time() - kept.stat().st_mtime < MISS:
            return answer
    except (OSError, ValueError, KeyError):
        pass
    best, offline = None, False
    for source in (lrclib, netease):
        try:
            answer = source(song)
        except (OSError, ValueError, KeyError, TypeError) as error:
            print(f"{source.__name__}: {error!r}", file=sys.stderr)
            offline = True
            continue
        if answer and answer["synced"]:
            best = answer
            break
        best = best or answer
    if not best and offline:
        return {"found": False, "offline": True}
    best = best or {"found": False}
    CACHE.mkdir(parents=True, exist_ok=True)
    kept.write_text(json.dumps(best))
    return best


if __name__ == "__main__":
    print(json.dumps(find(json.loads(sys.argv[1]))))
