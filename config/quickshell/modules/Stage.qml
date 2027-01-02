import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.components

// One surface for every panel: it dims nothing, closes on an outside click or Escape, and holds the keyboard.
PanelWindow {
    id: root
    readonly property bool full: ["session", "overview"].includes(Ui.panel)
    function source(): point {
        if (Ui.origin)
            return Ui.origin;
        const right = (width + Theme.barWidth(width)) / 2;
        return ({ observatory: Qt.point(width / 2, 22), controls: Qt.point(right - 60, 22), walls: Qt.point(width / 2, height) })[held] ?? Qt.point(width / 2, height / 2);
    }

    // Hyprland fades the whole surface in and out (config/hypr/hyprland/rules.lua), as only it can fade the
    // blur behind. So a panel leaves by taking the surface away, and the next one brings a new surface.
    property string held: ""    // the panel on show
    property bool leaving: false

    visible: held !== "" && !leaving
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rhine-stage"
    WlrLayershell.keyboardFocus: Ui.panel !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // The bar stays clickable under everything but the session screen.
    mask: Region {
        width: root.width
        height: root.height
        Region {
            intersection: Intersection.Subtract
            x: (root.width - Theme.barWidth(root.width)) / 2
            width: root.full ? 0 : Theme.barWidth(root.width)
            height: root.full ? 0 : Theme.barTop + Theme.barHeight
        }
    }

    Component.onCompleted: {
        screen = Ui.panelScreen;
        held = Ui.panel;
    }
    Connections {
        target: Ui
        function onPanelChanged() {
            if (root.held === "") {
                root.screen = Ui.panelScreen;
                root.held = Ui.panel;
            } else {
                root.leaving = true;
                gone.restart();
            }
        }
    }
    Timer {
        id: gone
        interval: 70     // one frame on any screen, so the old surface is gone before the new one comes
        onTriggered: {
            root.held = "";     // a panel always starts afresh
            root.leaving = false;
            root.screen = Ui.panelScreen;
            root.held = Ui.panel;
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: Ui.close()
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.close()

        Loader {
            id: loader
            focus: true
            anchors.fill: parent
            source: ({
                    observatory: "Observatory.qml",
                    controls: "Controls.qml",
                    launcher: "Launcher.qml",
                    walls: "Walls.qml",
                    session: "Session.qml",
                    tray: "TrayMenu.qml",
                    clipboard: "Clipboard.qml",
                    overview: "Overview.qml",
                    music: "Music.qml",
                    settings: "Settings.qml"
                })[root.held] ?? ""
            onLoaded: {
                Ui.card = [...item.children].find(c => c instanceof Panel) ?? null;
                grow.size = root.full ? 1 : 0.985;
                grow.from = root.source();
                enter.restart();
            }

            // Panels lean a little out of whatever opened them.
            transform: Scale {
                id: grow
                property real size: 1
                property point from
                origin.x: from.x
                origin.y: from.y
                xScale: size
                yScale: size
            }
            NumberAnimation { id: enter; target: grow; property: "size"; to: 1; duration: Theme.move; easing.type: Theme.ease }
        }
    }
}
