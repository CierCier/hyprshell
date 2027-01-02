pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// The lyrics of what is playing, from any player. scripts/lyrics.py finds them.
Singleton {
    id: root
    readonly property var player: Media.player
    readonly property string track: Media.active && player ? [player.trackTitle, player.trackArtist, player.trackAlbum, Math.round(player.length)].join("\n") : ""
    property string state: "none"       // none | looking | found | missing | offline
    property bool synced: false
    property string source: ""
    property list<var> lines: []
    property int current: -1
    property real now: 0
    property int watchers: 0            // views that follow every word
    readonly property string line: synced ? lines[current]?.text ?? "" : ""

    // Some players, Cider above all, correct their clock without saying so. This is how far off we are.
    property real drift: 0

    onTrackChanged: {
        state = "none";
        lines = [];
        synced = false;
        current = -1;
        drift = 0;
        finder.running = false;
        settle.stop();
        if (track !== "" && Prefs.lyrics)
            settle.restart();
    }
    Connections {
        target: Prefs
        function onLyricsChanged() { root.trackChanged(); }
    }
    // Players change title, artist and length one after another.
    Timer {
        id: settle
        interval: Theme.second / 2
        onTriggered: {
            if (!Media.active || !Prefs.lyrics)
                return;
            root.state = "looking";
            const meta = root.player.metadata, cider = /\.cider/i.test(root.player.dbusName);
            finder.asked = root.track;
            finder.command = ["python3", Quickshell.shellPath("scripts/lyrics.py"), JSON.stringify({
                    title: root.player.trackTitle,
                    artist: root.player.trackArtist,
                    album: root.player.trackAlbum,
                    length: root.player.lengthSupported ? root.player.length : 0,
                    url: String(meta["xesam:url"] ?? ""),
                    cider: cider ? String(meta["mpris:trackid"] ?? "cider") : ""
                })];
            finder.running = true;
        }
    }
    Process {
        id: finder
        property string asked
        stdout: StdioCollector {
            onStreamFinished: {
                if (finder.asked !== root.track || text === "")
                    return;
                const found = JSON.parse(text);
                root.lines = (found.lines ?? []).map((l, i, all) => Object.assign(l, { end: l.end ?? all[i + 1]?.t ?? root.player.length }));
                root.synced = found.synced ?? false;
                root.source = found.source ?? "";
                root.state = found.found ? "found" : found.offline ? "offline" : "missing";
                root.place();
            }
        }
    }
    Timer {
        running: root.state === "offline"
        interval: 30 * Theme.second
        onTriggered: settle.restart()
    }

    function place() {
        if (!synced || !player)
            return;
        now = player.position + drift;
        let i = -1;
        while (i + 1 < lines.length && lines[i + 1].t <= now + 0.05)
            i++;
        current = i;
        // Quick only while someone watches a word fill. Otherwise sleep until the next line.
        const next = lines[i + 1]?.t ?? now + 30, words = lines[i]?.words ?? [];
        tick.interval = watchers > 0 && now < words[words.length - 1]?.end ? 33 : Math.max(60, Math.min(5000, (next - now) * 1000));
    }
    function seek(t: real) {
        if (player?.canSeek) {
            player.position = t;
            drift = 0;
            place();
        }
    }
    onWatchersChanged: place()
    onDriftChanged: place()
    Timer {
        id: tick
        interval: Theme.second
        repeat: true
        running: root.synced && (root.player?.isPlaying ?? false)
        onTriggered: root.place()
        onRunningChanged: root.place()
    }
    Connections {
        target: root.player
        function onPositionChanged() { root.place(); }
    }

    Timer {
        running: root.synced && root.watchers > 0 && (root.player?.isPlaying ?? false)
        interval: 3 * Theme.second     // players drift, and do not say so
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            clock.command = ["busctl", "--user", "--timeout=1", "get-property", root.player.dbusName, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", "Position"];
            clock.running = true;
        }
    }
    Process {
        id: clock
        stdout: StdioCollector {
            onStreamFinished: {
                const at = Number(text.split(" ")[1]) / 1e6;
                const off = at - (root.player?.position ?? 0);
                // Stepped clocks jitter a little; only follow a real correction.
                if (text && Number.isFinite(off))
                    root.drift = Math.abs(off) > 0.12 && Math.abs(off) < 2 ? off : 0;
            }
        }
    }
}
