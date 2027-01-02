import QtQuick
import qs.theme

// A switch in the controls panel. With `more`, the right edge opens its page.
Arrive {
    id: root
    property string icon
    property string label
    property bool on: false
    property bool more: false
    property bool steps: false      // goes through several, so it is never on or off
    signal clicked
    signal opened

    implicitHeight: 48

    Lens {
        anchors.fill: parent
        active: root.on
        hovered: mouse.containsMouse
        pressed: mouse.pressed
        pointer: Qt.point(mouse.mouseX, mouse.mouseY)
    }
    Item {
        id: disc
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        // Deep glass says on from across the room; the tint of the tile alone did not.
        Lens {
            anchors.fill: parent
            visible: !root.steps
            radius: width / 2
            active: root.on
            depth: 0.85
        }
        Icon {
            anchors.centerIn: parent
            size: 17
            name: root.icon
            color: root.on ? Theme.main.overBlue : root.steps ? Theme.main.ink : Theme.main.sub
        }
    }
    Txt {
        anchors.left: disc.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: root.more ? 34 : 10
        anchors.verticalCenter: parent.verticalCenter
        font.weight: root.on ? Font.DemiBold : Font.Medium
        color: root.on ? Theme.main.blue : Theme.main.ink
        text: root.label
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    IconBtn {
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        visible: root.more
        quiet: true
        size: 14
        icon: "chevron-right"
        tint: root.on ? Theme.main.blue : Theme.main.sub
        onClicked: root.opened()
    }
}
