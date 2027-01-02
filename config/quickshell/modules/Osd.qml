import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.components

// Volume and brightness, on the tick ruler, near the floor of the screen.
PanelWindow {
    id: root
    property string kind: "volume"
    readonly property real level: kind === "volume" ? Audio.volume : kind === "mic" ? Audio.micVolume : Brightness.value
    readonly property bool off: kind === "volume" ? Audio.muted : kind === "mic" ? Audio.micMuted : false
    property bool armed: false

    screen: Ui.screen
    visible: hold.running
    anchors.bottom: true
    margins.bottom: 56
    implicitWidth: 400
    implicitHeight: 100
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rhine-osd"
    mask: Region {}

    function show(what: string) {
        // The panel has its own rulers, and levels settle as services start.
        if (!armed || Ui.panel === "controls")
            return;
        kind = what;
        hold.restart();
    }
    Timer { running: true; interval: Theme.read; onTriggered: root.armed = true }
    Timer { id: hold; interval: Prefs.levelSeconds * 1000 }

    Connections {
        target: Audio
        function onVolumeChanged() { root.show("volume"); }
        function onMutedChanged() { root.show("volume"); }
        function onMicMutedChanged() { root.show("mic"); }
    }
    Connections {
        target: Brightness
        function onValueChanged() { root.show("brightness"); }
    }

    Glass {
        id: card
        anchors.centerIn: parent
        width: 340
        height: 52
        radius: height / 2
        contours: false
        scale: hold.running ? 1 : 0.985
        Behavior on scale { Glide { duration: Theme.fade } }

        Icon {
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            size: 18
            color: Theme.main.ink
            name: root.kind === "volume" ? Audio.icon : root.kind === "mic" ? (Audio.micMuted ? "mic-off" : "mic") : "sun"
        }
        Ruler {
            x: 52
            width: 220
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 3
            interactive: false
            value: root.level
            dim: root.off
        }
        Num {
            anchors.right: parent.right
            anchors.rightMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Theme.title
            color: root.off ? Theme.main.faint : Theme.main.ink
            text: Math.round(root.level * 100)
        }
    }
}
