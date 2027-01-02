import QtQuick
import qs.theme

// Icon, ruler, Bodoni number.
Arrive {
    id: root
    property string icon
    property alias value: ruler.value
    property alias dim: ruler.dim
    property bool more: false      // keeps room for, and shows, the page arrow
    property bool spaced: more     // keeps the room only
    signal moved(real value)
    signal toggled
    signal opened

    implicitHeight: 36

    IconBtn {
        id: button
        x: -7
        anchors.verticalCenter: parent.verticalCenter
        size: 17
        icon: root.icon
        onClicked: root.toggled()
    }
    Ruler {
        id: ruler
        order: root.order
        anchors.left: button.right
        anchors.leftMargin: 6
        anchors.right: number.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 3
        onMoved: v => root.moved(v)
    }
    Num {
        id: number
        anchors.right: parent.right
        anchors.rightMargin: root.spaced ? 26 : 2
        anchors.verticalCenter: parent.verticalCenter
        width: 38     // fits 100
        horizontalAlignment: Text.AlignRight
        font.pixelSize: Theme.figure
        color: ruler.dim ? Theme.main.faint : Theme.main.ink
        text: Math.round(root.value * 100)
    }
    IconBtn {
        anchors.right: parent.right
        anchors.rightMargin: -6
        anchors.verticalCenter: parent.verticalCenter
        visible: root.more
        quiet: true
        size: 14
        icon: "chevron-right"
        tint: Theme.main.sub
        onClicked: root.opened()
    }
}
