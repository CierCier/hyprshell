import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// A strip of skies along the floor. Arrow keys look, Enter keeps.
Item {
    id: root
    property string group: ""
    readonly property list<string> groups: [...new Set(Wall.files.map(f => of(f)))]
    readonly property list<string> shown: Wall.files.filter(f => group === "" || of(f) === group)

    function of(file: string): string {
        return file.startsWith(Wall.folder + "/") ? file.slice(Wall.folder.length + 1).split("/").slice(0, -1)[0] ?? "other" : "rhine lab";
    }
    Component.onCompleted: Wall.scan()

    Panel {
        focus: true
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        width: Math.min(parent.width - 80, 1320)
        height: 236

        Track {
            id: folder
            radius: Theme.control
            active: true
        }
        Row {
            id: tabs
            x: 22
            y: 16
            spacing: 4
            Repeater {
                model: ["", ...root.groups]
                Item {
                    id: tab
                    required property string modelData
                    readonly property bool on: root.group === modelData
                    width: name.width + 22
                    height: 28
                    onOnChanged: if (on) folder.resting = tab
                    Component.onCompleted: if (on) folder.resting = tab
                    Txt {
                        id: name
                        anchors.centerIn: parent
                        font.weight: Font.Medium
                        color: tab.on ? Theme.main.blue : over.containsMouse ? Theme.main.ink : Theme.main.sub
                        text: tab.modelData === "" ? "All" : tab.modelData.charAt(0).toUpperCase() + tab.modelData.slice(1).replace(/[-_]/g, " ")
                    }
                    MouseArea {
                        id: over
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            settle.restart();
                            root.group = tab.modelData;
                            strip.currentIndex = 0;
                        }
                    }
                }
            }
        }

        Item {
            clip: true
            x: 22
            y: 58
            width: parent.width - 44
            height: 158
            ListView {
                id: strip
                anchors.fill: parent
                focus: true
                orientation: ListView.Horizontal
                spacing: 12
                model: root.shown
                keyNavigationEnabled: true
                highlightMoveDuration: settle.running ? 0 : Theme.drift     // opens where it should be, without running there
                preferredHighlightBegin: width / 2 - 126
                preferredHighlightEnd: width / 2 + 126
                highlightRangeMode: ListView.ApplyRange
                onCountChanged: {
                    settle.restart();
                    currentIndex = Math.max(0, root.shown.indexOf(Wall.path));
                    positionViewAtIndex(currentIndex, ListView.Center);
                }
                Timer { id: settle; interval: Theme.still }
                Keys.onReturnPressed: Wall.set(root.shown[currentIndex])
                WheelHandler {
                    onWheel: w => strip.currentIndex = Math.max(0, Math.min(strip.count - 1, strip.currentIndex + (w.angleDelta.y > 0 ? -1 : 1)))
                }

                delegate: Arrive {
                    id: plate
                    order: Math.min(8, Math.abs(index - strip.currentIndex)) * 1.5
                    dy: 8
                    required property int index
                    required property string modelData
                    readonly property bool kept: Wall.path === modelData
                    width: 252
                    height: 158
                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: plate.ListView.isCurrentItem ? 0 : 5
                        radius: Theme.control
                        color: "transparent"
                        Behavior on anchors.margins { Glide { duration: Theme.fade } }
                        Image {
                            anchors.fill: parent
                            asynchronous: true
                            source: `file://${plate.modelData}`
                            sourceSize.width: 504
                            fillMode: Image.PreserveAspectCrop
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.fade } }
                        }
                    }
                    // The one under the lens.
                    Lens {
                        anchors.fill: parent
                        opacity: plate.ListView.isCurrentItem ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fade } }
                    }
                    // Deep enough blue for the tick to read over any picture.
                    Lens {
                        visible: plate.kept
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        width: 24
                        height: 24
                        radius: Theme.row
                        glow: Theme.sky.blue
                        active: true
                        depth: 0.82
                        Icon {
                            anchors.centerIn: parent
                            name: "check"
                            size: 13
                            stroke: 2
                            color: Theme.sky.moonLit
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            strip.currentIndex = plate.index;
                            Wall.set(plate.modelData);
                        }
                    }
                }
            }
        }
    }
}
