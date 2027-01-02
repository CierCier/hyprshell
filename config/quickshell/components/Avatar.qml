import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.theme

ClippingRectangle {
    radius: Theme.tile
    color: Theme.main.hover
    Image {
        anchors.fill: parent
        source: `file://${Quickshell.env("HOME")}/.avatar`
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
