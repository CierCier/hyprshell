//@ pragma UseQApplication
//@ pragma ShellId rhine
//@ pragma IconTheme rose-pine-dawn
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules

// Rhine Lab desktop shell. The README has the map.
ShellRoot {
    FontLoader { source: "fonts/BodoniModa-Regular.ttf" }
    FontLoader { source: "fonts/BodoniModa-Italic.ttf" }
    FontLoader { source: "fonts/BodoniModa-SemiBold.ttf" }

    Variants {
        model: Quickshell.screens
        Wallpaper {}
    }
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    // Kept a while after closing, so reopening is instant, then let go with its graphics memory.
    LazyLoader {
        id: stage
        Stage {}
    }
    Timer {
        id: drop
        interval: 20000     // the next panel opens faster if this one is still loaded, but it costs memory
        onTriggered: stage.active = false
    }
    Connections {
        target: Ui
        function onPanelChanged() {
            if (Ui.panel === "") {
                drop.restart();
            } else {
                drop.stop();
                stage.active = true;
            }
        }
    }
    LazyLoader {
        active: Shot.open
        CaptureStage {}
    }
    Toasts {}
    Osd {}
    Polkit {}
    LockScreen {}

    Component.onCompleted: {
        Clip.list();    // the history records from the start, not from the first look
        Idle.watch();
    }

    IpcHandler {
        target: "shell"
        function ping(): void {}    // `rhine start` waits for this
        function toggle(panel: string): void { Ui.toggle(panel) }
        function close(): void { Shot.close(); Ui.close() }
        function capture(mode: string): void { Shot.take(mode) }    // area | copy | text | screen
        function lock(): void { Lock.lock() }
        function edit(path: string): void { Shot.edit(path) }
        function night(): void { Prefs.night = !Prefs.night }
        function dnd(): void { Prefs.dnd = !Prefs.dnd }
        function awake(on: bool): void { Sys.awake = on }
        function wallpaper(path: string): void { Wall.set(path) }
    }
}
