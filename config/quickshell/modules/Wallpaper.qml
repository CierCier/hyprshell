import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services

// The sky. Fades up from black at login, and crossfades when the picture changes.
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "rhine-wallpaper"
    color: "black"
    mask: Region {}     // nothing to click, so the pointer never wakes the shell here

    property Image front: a
    readonly property string wanted: Qt.url(`file://${Wall.path}`).toString()
    onWantedChanged: load()
    Component.onCompleted: load()

    function load() {
        const back = front === a ? b : a;
        back.source = wanted;
        if (back.status === Image.Ready)
            swap(back);
    }
    function swap(next: Image) {
        front = next;
    }

    component Plate: Image {
        anchors.fill: parent
        asynchronous: true
        cache: false
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width * root.screen.devicePixelRatio, 0)
        z: root.front === this ? 1 : 0
        opacity: root.front === this ? 1 : 0
        onStatusChanged: if (status === Image.Ready && root.front !== this && source.toString() === root.wanted) root.swap(this)
        Behavior on opacity { NumberAnimation { duration: Theme.long; easing.type: Easing.InOutQuad } }
        onOpacityChanged: if (opacity === 0 && root.front !== this && source.toString() !== root.wanted) source = ""     // let the old picture go
    }
    Plate { id: a }
    Plate { id: b }
}
