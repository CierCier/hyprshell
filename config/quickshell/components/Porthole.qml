import QtQuick
import qs.theme

// Cuts a list off at its edges, but far enough out to spare the shadows of its rows. Give this the list's
// place and size, and let the list fill it. The list itself does not clip.
Item {
    default property alias content: view.data

    Item {
        anchors.fill: parent
        anchors.margins: -Theme.lift
        clip: true
        Item {
            id: view
            anchors.fill: parent
            anchors.margins: Theme.lift
        }
    }
}
