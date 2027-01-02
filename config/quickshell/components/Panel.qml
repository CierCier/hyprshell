import QtQuick

// A glass card inside the stage. Swallows clicks so they do not close it.
FocusScope {
    id: root
    property alias radius: glass.radius
    property alias contours: glass.contours
    default property alias content: glass.content

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }
    Glass {
        id: glass
        anchors.fill: parent
    }
}
