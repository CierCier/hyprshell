import QtQuick
import qs.theme

// The login screen's password row: a soft field with a blue arrow beside it.
FocusScope {
    id: root
    property Tone pal: Theme.main
    property string icon
    property string hint
    property bool secret: false
    property alias text: input.text
    property alias input: input
    signal accepted
    signal key(var event)    // every key first; accept the event to keep it from the field

    implicitHeight: 46

    Lens {
        anchors.fill: parent
        anchors.rightMargin: 56
        pal: root.pal
        active: input.activeFocus
        depth: 0.05

        Icon {
            id: glyph
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            color: root.pal.faint
        }
        TextInput {
            id: input
            anchors.left: glyph.right
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            focus: true
            clip: true
            color: root.pal.ink
            selectionColor: root.pal.blue
            selectedTextColor: root.pal.overBlue
            font.family: Theme.sans
            font.pixelSize: Theme.large
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            onAccepted: root.accepted()
            Keys.onPressed: e => root.key(e)
            Txt {
                visible: input.text === ""
                color: root.pal.faint
                font.pixelSize: Theme.large
                text: root.hint
            }
        }
    }
    Lens {
        anchors.right: parent.right
        width: 46
        height: 46
        pal: root.pal
        active: true
        hovered: go.containsMouse
        pressed: go.pressed
        pointer: Qt.point(go.mouseX, go.mouseY)
        Icon {
            anchors.centerIn: parent
            name: "arrow-right"
            size: 20
            color: root.pal.blue
        }
        MouseArea {
            id: go
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.accepted()
        }
    }
}
