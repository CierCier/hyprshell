import QtQuick
import qs.theme

// A row in a list. The list's Track puts the glass under it.
Item {
    id: root
    property string icon
    property string label
    property string note
    property bool current: false
    readonly property alias hovered: mouse.containsMouse
    signal clicked
    signal rightClicked

    implicitHeight: 42

    Icon {
        id: glyph
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        color: root.current ? Theme.main.blue : Theme.main.sub
    }
    Txt {
        anchors.left: glyph.right
        anchors.leftMargin: 12
        anchors.right: side.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        font.weight: root.current ? Font.DemiBold : Font.Normal
        text: root.label
    }
    Txt {
        id: side
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: Theme.small
        color: root.current ? Theme.main.blue : Theme.main.faint
        text: root.note
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
}
