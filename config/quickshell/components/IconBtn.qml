import QtQuick
import qs.theme

// A round glass button. `quiet` shows its glass only under the pointer; `bare` leaves it to a Track.
Item {
    id: root
    property Tone pal: Theme.main
    property string icon
    property real size: 16
    property color tint: pal.ink
    property bool on: false
    property bool quiet: false
    property bool bare: false
    readonly property alias hovered: mouse.containsMouse
    signal clicked
    signal rightClicked
    signal scrolled(real steps)

    implicitWidth: size + 14
    implicitHeight: size + 14

    Lens {
        anchors.fill: parent
        visible: opacity > 0
        opacity: !root.bare && (!root.quiet || root.on || mouse.containsMouse) ? 1 : 0
        pal: root.pal
        radius: height / 2
        active: root.on
        hovered: mouse.containsMouse
        pressed: mouse.pressed
        pointer: Qt.point(mouse.mouseX, mouse.mouseY)
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.size
        color: root.on ? root.pal.blue : root.tint
        scale: mouse.pressed ? 0.95 : 1
        Behavior on scale { NumberAnimation { duration: Theme.touch } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
        onWheel: w => root.scrolled(w.angleDelta.y / 120)
    }
}
