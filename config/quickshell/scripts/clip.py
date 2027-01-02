#!/usr/bin/env python3
"""Clipboard history for the shell: text, links, colours, images and files, searchable, in SQLite.

clip.py serve   what Clip.qml runs. Watches the clipboard and answers one JSON request per line.
clip.py store   run by wl-paste for every copy. Prints "new ID".

Copies a password manager marks as sensitive are never stored. New images are read by the local
OCR service, when it is there, so that search finds the words in them.
"""
import ctypes
import hashlib
import json
import os
import re
import shutil
import signal
import sqlite3
import struct
import subprocess
import sys
import threading
import time
from pathlib import Path
from urllib.parse import unquote, urlparse

HOME = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "rhine/clipboard"
CLIPSE = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "clipse/clipboard_history.json"
MAX_TEXT = 2_000_000
MAX_IMAGE = 60_000_000
KEEP = int(os.environ.get("RHINE_CLIP_KEEP") or 20_000)     # unpinned entries, counted when this starts
IMAGES = {"image/png": "png", "image/jpeg": "jpg", "image/webp": "webp", "image/gif": "gif", "image/bmp": "bmp"}
COLOR = re.compile(r"#(?:[0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})|(?:rgb|hsl)a?\([\d\s.,%/]+\)", re.I)
LINK = re.compile(r"(?:https?|ftp)://\S+|mailto:\S+", re.I)


def leave_with_parent():
    """The watcher ends when this process does, however it ends."""
    ctypes.CDLL(None).prctl(1, signal.SIGTERM)      # PR_SET_PDEATHSIG


def connect():
    os.umask(0o077)
    HOME.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(HOME / "history.db", timeout=5, check_same_thread=False)
    db.row_factory = sqlite3.Row
    db.executescript("""
        PRAGMA journal_mode = WAL;
        PRAGMA secure_delete = ON;
        CREATE TABLE IF NOT EXISTS items (
            id INTEGER PRIMARY KEY AUTOINCREMENT, hash TEXT UNIQUE, kind TEXT, text TEXT, path TEXT,
            width INTEGER DEFAULT 0, height INTEGER DEFAULT 0, size INTEGER DEFAULT 0,
            app TEXT DEFAULT '', words TEXT DEFAULT '', pinned INTEGER DEFAULT 0, used REAL);
        CREATE INDEX IF NOT EXISTS recent ON items (used DESC);
    """)
    return db


def kind_of(text):
    line = text.strip()
    if COLOR.fullmatch(line):
        return "color"
    if LINK.fullmatch(line):
        return "link"
    return "text"


def png_size(data):
    return struct.unpack(">II", data[16:24]) if data[:8] == b"\x89PNG\r\n\x1a\n" and len(data) > 24 else (0, 0)


def put(db, kind, text="", path="", data=None, ext="", app="", used=None, pinned=0):
    """Add an entry, or move it to the top when it is already there. Returns its id."""
    digest = hashlib.sha256(data if data is not None else f"{'files' if kind == 'files' else 'text'}\n{text}".encode()).hexdigest()
    used = used or time.time()
    old = db.execute("SELECT id FROM items WHERE hash = ?", (digest,)).fetchone()
    if old:
        db.execute("UPDATE items SET used = max(used, ?), app = CASE WHEN ? = '' THEN app ELSE ? END WHERE id = ?", (used, app, app, old["id"]))
        db.commit()
        return old["id"]
    width = height = 0
    size = len(text.encode())
    if data is not None:
        width, height = png_size(data)
        size = len(data)
        kept = HOME / f"{digest[:24]}.{ext}"
        if path:
            try:
                os.link(path, kept)     # clipse's own file, without a second copy on disk
            except OSError:
                kept.write_bytes(data)
        else:
            kept.write_bytes(data)
        path = str(kept)
    row = db.execute("INSERT INTO items (hash, kind, text, path, width, height, size, app, pinned, used) VALUES (?,?,?,?,?,?,?,?,?,?)",
                     (digest, kind, text, path, width, height, size, app, pinned, used))
    db.commit()
    return row.lastrowid


def paste(mime):
    return subprocess.run(["wl-paste", "--no-newline", "--type", mime], capture_output=True, timeout=10).stdout


def active_app():
    try:
        out = subprocess.run(["hyprctl", "activewindow", "-j"], capture_output=True, timeout=1).stdout
        return json.loads(out).get("class", "")
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return ""


def offered():
    return subprocess.run(["wl-paste", "--list-types"], capture_output=True, text=True, timeout=5).stdout.split("\n")


def store():
    sys.stdin.buffer.read()     # let wl-paste finish; the right type is asked for below
    if os.environ.get("CLIPBOARD_STATE") not in (None, "data"):
        return
    types = offered()
    if "x-kde-passwordManagerHint" in types:
        return
    kind, text, data, ext = "", "", None, ""
    image = next((t for t in IMAGES if t in types), None)
    plain = next((t for t in ("text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING") if t in types), None)
    if "text/uri-list" in types and (uris := [u for u in paste("text/uri-list").decode(errors="replace").split() if u.startswith("file://")]):
        kind, text = "files", "\n".join(uris)
    elif image and not plain:
        data = paste(image)
        if 0 < len(data) <= MAX_IMAGE:
            kind, ext = "image", IMAGES[image]
    elif plain:
        text = paste(plain).decode(errors="replace").replace("\0", "")
        if text.strip() and len(text) <= MAX_TEXT:
            kind = kind_of(text)
    # If something else was copied meanwhile, what was read may be that, and it may be a password. It gets its own turn.
    if kind and offered() == types:
        db = connect()
        seen(db)
        print("new", put(db, kind, text=text, data=data if kind == "image" else None, ext=ext, app=active_app()), flush=True)


def seen(db):
    """Note that clipse holds nothing newer for us to take, so that what you delete here stays deleted."""
    db.execute(f"PRAGMA user_version = {int(time.time()) + 1}")


def bring_clipse(db):
    """Take what clipse recorded while this was not running. The first time, that is everything."""
    last = db.execute("PRAGMA user_version").fetchone()[0]
    try:
        past = json.loads(CLIPSE.read_text())["clipboardHistory"]
    except (OSError, ValueError, KeyError):
        return
    for entry in reversed(past):
        try:
            used = time.mktime(time.strptime(entry["recorded"][:19], "%Y-%m-%d %H:%M:%S"))
            if used < last:
                continue
            source = entry.get("filePath") or "null"
            pinned = int(bool(entry.get("pinned")))
            if source not in ("null", ""):
                put(db, "image", data=Path(source).read_bytes(), path=source, ext=Path(source).suffix[1:] or "png", used=used, pinned=pinned)
            elif entry["value"].strip():
                put(db, kind_of(entry["value"]), text=entry["value"], used=used, pinned=pinned)
        except (OSError, ValueError, KeyError):
            continue
    seen(db)


def remove(db, where, args=()):
    for row in db.execute(f"SELECT path FROM items WHERE {where}", args).fetchall():
        if row["path"] and Path(row["path"]).parent == HOME:
            Path(row["path"]).unlink(missing_ok=True)
    db.execute(f"DELETE FROM items WHERE {where}", args)
    db.commit()


def shown(row):
    """What the list needs. The whole text is asked for separately."""
    text = row["text"] or ""
    item = {k: row[k] for k in ("id", "kind", "path", "width", "height", "size", "app", "pinned", "used")}
    item["head"] = text[:600]
    item["lines"] = text.count("\n") + 1
    item["code"] = row["kind"] == "text" and item["lines"] > 1 and bool(re.search(r"[{};]\s*$|^\s{2,}\S|^\s*(def|fn|import|const|let|#include|\$)\b", text[:2000], re.M))
    item["words"] = (row["words"] or "")[:600]
    if row["kind"] == "files":
        paths = [unquote(urlparse(u).path) for u in text.split("\n")]
        item["files"] = [{"path": p, "name": os.path.basename(p.rstrip("/")) or p, "dir": os.path.isdir(p), "gone": not os.path.exists(p)} for p in paths[:200]]
    return item


class Server:
    def __init__(self):
        self.db = connect()
        self.lock = threading.Lock()
        self.out = threading.Lock()
        self.read = False       # whether to look for words in new images; Clip.qml says

    def say(self, **message):
        with self.out:
            print(json.dumps(message), flush=True)

    def read_image(self, ident):
        """Put the words of an image into the index."""
        with self.lock:
            row = self.db.execute("SELECT path, kind, words FROM items WHERE id = ?", (ident,)).fetchone()
        if not row or row["kind"] != "image" or row["words"] or not shutil.which("ocr-daemon"):
            return row["words"] if row else ""
        try:
            words = subprocess.run(["ocr-daemon", "--request", row["path"]], capture_output=True, text=True, timeout=60).stdout.strip()
        except (OSError, subprocess.TimeoutExpired):
            return ""
        with self.lock:
            self.db.execute("UPDATE items SET words = ? WHERE id = ? AND path = ?", (words, ident, row["path"]))
            self.db.commit()
        return words

    def watch(self):
        while True:
            with subprocess.Popen(["wl-paste", "--watch", sys.executable, __file__, "store"], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, text=True, preexec_fn=leave_with_parent) as self.watcher:
                for line in self.watcher.stdout:
                    if line.startswith("new "):
                        self.say(event="new")
                        if self.read:
                            self.read_image(int(line.split()[1]))
            time.sleep(5)

    def list(self, q="", kind="", limit=80, **_):
        where, args = [], []
        if kind == "pinned":
            where.append("pinned = 1")
        elif kind:
            where.append("kind = ?")
            args.append(kind)
        for word in q.split():
            like = "%" + re.sub(r"([\\%_])", r"\\\1", word) + "%"
            where.append(r"(text LIKE ? ESCAPE '\' OR words LIKE ? ESCAPE '\' OR app LIKE ? ESCAPE '\')")
            args += [like] * 3
        rows = self.db.execute(f"SELECT * FROM items WHERE {' AND '.join(where) or '1'} ORDER BY used DESC LIMIT ?", (*args, limit)).fetchall()
        return {"items": [shown(r) for r in rows]}

    def full(self, id, **_):
        row = self.db.execute("SELECT text FROM items WHERE id = ?", (id,)).fetchone()
        return {"id": id, "text": row["text"] if row else ""}

    def copy(self, id, words=False, **_):
        row = self.db.execute("SELECT * FROM items WHERE id = ?", (id,)).fetchone()
        if not row or row["kind"] == "image" and not Path(row["path"]).exists():
            return {"ok": False}
        if words:
            mime, data = "text/plain;charset=utf-8", row["words"].encode()
        elif row["kind"] == "image":
            ext = Path(row["path"]).suffix[1:]
            mime, data = next((m for m, e in IMAGES.items() if e == ext), "image/png"), Path(row["path"]).read_bytes()
        elif row["kind"] == "files":
            mime, data = "text/uri-list", (row["text"].replace("\n", "\r\n") + "\r\n").encode()
        else:
            mime, data = "text/plain;charset=utf-8", row["text"].encode()
        done = subprocess.run(["wl-copy", "--type", mime], input=data, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)
        return {"ok": done.returncode == 0}

    def pin(self, id, **_):
        self.db.execute("UPDATE items SET pinned = 1 - pinned WHERE id = ?", (id,))
        self.db.commit()
        return {}

    def delete(self, id, **_):
        remove(self.db, "id = ?", (id,))
        return {}

    def set(self, read=True, **_):
        self.read = read
        return {}

    def clear(self, **_):
        remove(self.db, "pinned = 0")
        return {}

    def edit(self, id, text, **_):
        """Replace the text of an entry, and merge it if the result already exists."""
        old = self.db.execute("SELECT pinned, app FROM items WHERE id = ?", (id,)).fetchone()
        remove(self.db, "id = ?", (id,))
        return {"id": put(self.db, kind_of(text), text=text, app=old["app"] if old else "", pinned=old["pinned"] if old else 0)}

    def run(self):
        bring_clipse(self.db)
        remove(self.db, "pinned = 0 AND id NOT IN (SELECT id FROM items ORDER BY used DESC LIMIT ?)", (KEEP,))
        threading.Thread(target=self.watch, daemon=True).start()
        self.say(event="ready")
        for line in sys.stdin:
            try:
                ask = json.loads(line)
                op = ask.pop("op")
                if op in ("set", "list", "full", "copy", "pin", "delete", "clear", "edit"):
                    with self.lock:
                        answer = getattr(self, op)(**ask)
                else:
                    continue
                self.say(op=op, n=ask.get("n", 0), **answer)
            except Exception as error:      # one bad request must not end the history
                print(f"clip: {error!r}", file=sys.stderr, flush=True)
        self.watcher.terminate()


if __name__ == "__main__":
    if sys.argv[1:] == ["store"]:
        store()
    elif sys.argv[1:] == ["serve"]:
        Server().run()
    else:
        sys.exit(__doc__)
