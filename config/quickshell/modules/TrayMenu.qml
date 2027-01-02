import QtQuick
import Quickshell
import qs.theme
import qs.services
import qs.components

// Tray menus in the shell's own glass. Submenus open in place.
Item {
    id: root
    property var trail: []    // menus above the one on show

    Connections {
        target: Ui
        function onTrayItemChanged() {
            root.trail = [];
            if (!Ui.trayItem)
                Ui.close();
        }
    }

    QsMenuOpener {
        id: opener
        menu: root.trail.length > 0 ? root.trail[root.trail.length - 1] : Ui.trayItem?.menu ?? null
    }

    Panel {
        focus: true
        x: Math.max(8, Math.min(root.width - width - 8, Ui.trayX - width / 2))
        y: Theme.barTop + Theme.barHeight + 8
        width: 250
        height: list.height + 16
        radius: Theme.tile
        contours: false

        Track {
            id: lens
            radius: Theme.chip
        }
        Column {
            id: list
            x: 8
            y: 8
            width: parent.width - 16
            Choice {
                width: parent.width
                height: 34
                visible: root.trail.length > 0
                icon: "arrow-left"
                label: "Back"
                onHoveredChanged: lens.look(this, hovered)
                onClicked: root.trail = root.trail.slice(0, -1)
            }
            Repeater {
                model: opener.children
                Item {
                    id: entry
                    required property QsMenuEntry modelData
                    width: list.width
                    height: modelData.isSeparator ? 11 : 32
                    Rectangle {
                        visible: entry.modelData.isSeparator
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10
                        width: parent.width - 20
                        height: 1
                        color: Theme.main.line
                    }
                    Txt {
                        visible: !entry.modelData.isSeparator
                        anchors.verticalCenter: parent.verticalCenter
                        x: 12
                        width: parent.width - 40
                        color: entry.modelData.enabled ? Theme.main.ink : Theme.main.faint
                        text: entry.modelData.text
                    }
                    Icon {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        size: 14
                        visible: name !== ""
                        name: entry.modelData.hasChildren ? "chevron-right" : entry.modelData.checkState === Qt.Checked ? "check" : ""
                        color: Theme.main.blue
                    }
                    MouseArea {
                        onContainsMouseChanged: lens.look(entry, containsMouse)
                        anchors.fill: parent
                        enabled: entry.modelData.enabled && !entry.modelData.isSeparator
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (entry.modelData.hasChildren) {
                                root.trail = [...root.trail, entry.modelData];
                            } else {
                                entry.modelData.triggered();
                                Ui.close();
                            }
                        }
                    }
                }
            }
        }
    }
}
