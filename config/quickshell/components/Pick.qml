import QtQuick
import qs.theme

// One of a few. The glass lies under the chosen one and goes to the next.
Item {
    id: root
    property var options: []    // [[value, label], ...]
    property var value
    signal chosen(var value)

    implicitWidth: row.width
    implicitHeight: 36

    Track {
        id: over
        radius: Theme.row
    }
    Track {
        id: lens
        radius: Theme.row
        active: true
    }
    Row {
        id: row
        Repeater {
            model: root.options
            Item {
                id: option
                required property var modelData
                readonly property bool here: modelData[0] === root.value
                onHereChanged: if (here) lens.resting = this
                Component.onCompleted: if (here) lens.resting = this
                width: Math.max(40, label.implicitWidth + 24)
                height: root.height
                Txt {
                    id: label
                    anchors.centerIn: parent
                    font.weight: option.here ? Font.DemiBold : Font.Normal
                    color: option.here ? Theme.main.blue : Theme.main.sub
                    text: option.modelData[1]
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: over.look(option, containsMouse && !option.here)
                    onClicked: {
                        over.look(option, false);
                        root.chosen(option.modelData[0]);
                    }
                }
            }
        }
    }
}
