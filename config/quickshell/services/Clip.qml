pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Clipboard history. scripts/clip.py keeps it; this asks for what the panel shows.
Singleton {
    id: root
    property string query: ""
    property string kind: ""            // "" | text | link | color | image | files | pinned
    property list<var> items: []
    property int asked: 0               // the newest list request; older answers are dropped
    signal listed
    signal filled(int id, string text)  // the whole text of one entry
    signal arrived                      // something was copied
    property bool failed: false         // the last copy did not work
    signal wrote(int id)                // an edit was saved under this id

    onQueryChanged: list()
    onKindChanged: list()

    function send(op: string, more = {}) {
        if (keeper.running)
            keeper.write(JSON.stringify(Object.assign({ op }, more)) + "\n");
    }
    function list() {
        asked++;
        send("list", { n: asked, q: query, kind, limit: 200 });
    }
    function act(op: string, id: int) {
        send(op, { id });
        list();
    }

    // Copies an entry and, unless told otherwise, pastes it where you were typing.
    property bool typing: false
    property string target: ""         // the window you were in
    function use(id: int, paste: bool, words = false) {
        typing = paste;
        target = Hyprland.activeToplevel?.address ?? "";
        failed = false;
        send("copy", { id, words });
    }
    Timer {
        id: press
        interval: 220   // the panel gives the keyboard back first
        onTriggered: {
            if (!root.target || Hyprland.activeToplevel?.address !== root.target)
                return;     // you have moved on, so it is only copied
            const app = Hyprland.activeToplevel?.lastIpcObject?.class ?? "";
            const mods = /kitty|foot|alacritty|ghostty|wezterm|konsole|terminal/i.test(app) ? "CTRL SHIFT" : "CTRL";
            Ui.dispatch(`hl.dsp.send_shortcut({ mods = "${mods}", key = "V", window = "address:0x${root.target}" })`, `sendshortcut ${mods}, V, address:0x${root.target}`);
        }
    }

    Process {
        id: keeper
        running: true
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("scripts/clip.py"), "serve"]
        stdout: SplitParser {
            onRead: line => {
                const m = JSON.parse(line);
                if (m.event) {
                    root.arrived();
                } else if (m.op === "list" && m.n === root.asked) {
                    root.items = m.items;
                    root.listed();
                } else if (m.op === "full") {
                    root.filled(m.id, m.text);
                } else if (m.op === "edit") {
                    root.wrote(m.id);
                    root.list();
                } else if (m.op === "copy" && !m.ok) {
                    root.failed = true;
                } else if (m.op === "copy") {
                    Ui.close();
                    if (root.typing)
                        press.restart();
                }
            }
        }
        onExited: again.restart()
    }
    Timer {
        id: again
        interval: 4000
        onTriggered: keeper.running = true
    }
}
