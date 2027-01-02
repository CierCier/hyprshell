pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which panel is open, and on which screen.
Singleton {
    id: root
    property string panel: ""   // observatory | controls | launcher | walls | session | tray | clipboard | overview | capture | music | settings
    property string page: ""    // sub-page of the controls panel: wifi | bluetooth | audio
    property var trayItem: null
    readonly property string home: Quickshell.env("HOME")
    property real trayX: 0

    readonly property ShellScreen screen: {
        const name = Hyprland.focusedMonitor?.name;
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
    }

    property ShellScreen panelScreen: null    // where the open panel lives
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!Quickshell.screens.includes(root.panelScreen))
                root.close();
        }
    }

    property Item card: null     // the open panel itself; null when it fills the screen
    property var origin: null    // the spot a panel grows from, when a button opened it

    function open(name: string, subPage = "", from = null) {
        origin = from ? from.mapToItem(null, from.width / 2, from.height / 2) : null;
        if (panel === "" || panelScreen !== screen)
            panelScreen = screen;
        page = subPage;
        panel = name;
    }
    function toggle(name: string, from = null) {
        if (panel === name)
            close();
        else
            open(name, "", from);
    }
    function close() {
        panel = "";
    }
    function run(command: list<string>) {
        Quickshell.execDetached(command);
    }
    // For anything that may open an app. Hyprland starts it, as it does for shortcuts, so it gets
    // the session's environment and not this shell's memory settings (local/bin/rhine).
    function launch(command: list<string>, folder = "") {
        const quoted = list => list.map(s => `'${s.replace(/'/g, `'\\''`)}'`).join(" ");
        const line = (folder ? `cd -- ${quoted([folder])}; ` : "") + "exec " + quoted(command);
        const text = line.replace(/[\\"]/g, "\\$&").replace(/\n/g, "\\n");
        dispatch(`hl.dsp.exec_cmd("${text}")`, `exec ${line}`);
    }

    // Hyprland's Lua config takes Lua expressions as dispatches.
    function dispatch(lua: string, classic: string) {
        Hyprland.dispatch(Hyprland.usingLua ? lua : classic);
    }
    // When a panel closes, Hyprland gives the keyboard back to the window you were in and follows it to
    // its workspace. So going anywhere closes the panel first, and leaves once that has happened.
    property var trip: null
    function go(lua: string, classic: string) {
        if (panel === "") {
            dispatch(lua, classic);
            return;
        }
        trip = [lua, classic];
        close();
        late.restart();
    }
    function depart() {
        late.stop();
        if (trip)
            dispatch(...trip);
        trip = null;
    }
    Timer {
        id: late
        interval: 100       // no window had the keyboard, so nothing says it is back
        onTriggered: root.depart()
    }
    Connections {
        target: Hyprland
        enabled: root.trip !== null
        function onRawEvent(event) {
            if (event.name === "activewindowv2")
                root.depart();
        }
    }
    function focusWorkspace(id: string) {
        go(`hl.dsp.focus({ workspace = "${id}" })`, `workspace ${id}`);
    }
    function focusWindow(address: string) {
        go(`hl.dsp.focus({ window = "address:0x${address}" })`, `focuswindow address:0x${address}`);
    }
}
