import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// Lies over everything while you capture. Until there is something to mark up it takes no keyboard, so
// windows, menus and panels stay as they were. Its few keys come from hypr/hyprland/keybinds.lua then.
PanelWindow {
    id: root
    readonly property bool typing: Shot.loose || Shot.mode === "area" && work.chosen && !work.dragging

    screen: Shot.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rhine-capture"
    WlrLayershell.keyboardFocus: typing || nudge ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function borrow(keys: bool) {
        const map = keys ? "capture" : "reset";
        Ui.dispatch(`hl.dsp.submap("${map}")`, `submap ${map}`);
    }
    onTypingChanged: borrow(!typing)
    Component.onCompleted: if (!typing) borrow(true)
    Component.onDestruction: borrow(false)

    GlobalShortcut { appid: "rhine"; name: "capture-leave"; onPressed: Shot.close() }
    GlobalShortcut { appid: "rhine"; name: "capture-all"; onPressed: if (!work.chosen) work.settle(work.everything) }
    GlobalShortcut { appid: "rhine"; name: "capture-colour"; onPressed: if (!work.chosen) work.takeColor() }
    // An open menu keeps the pointer to itself. It is in the picture already, so let it close: that takes
    // the keyboard, for a moment.
    property bool nudge: false
    SequentialAnimation {
        running: true
        PauseAnimation { duration: 120 }     // long enough for the pointer to have been reported
        ScriptAction { script: root.nudge = !work.pointed && !root.typing }
        PauseAnimation { duration: 60 }      // long enough for the menu to notice
        ScriptAction { script: root.nudge = false }
    }

    Capture {
        id: work
        anchors.fill: parent
    }
}
