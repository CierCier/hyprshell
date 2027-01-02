import QtQuick
import qs.theme
import qs.services
import qs.components

// Every choice, by subject. A row names a value in services/Prefs.qml and the choices for it, or none for free text.
Item {
    id: root
    readonly property var yes: [[true, "On"], [false, "Off"]]
    readonly property var minutes: [[0, "Never"], [1, "1"], [2, "2"], [5, "5"], [10, "10"], [15, "15"], [30, "30"]]
    readonly property var subjects: [
        { name: "Look", icon: "sparkles", rows: [
            ["night", "Colours", [[false, "Day"], [true, "Night"]]],
            ["solid", "Panels", [[false, "Glass"], [true, "Solid"]]],
            ["contours", "Contour lines", yes],
            ["corners", "Corners", [[0.5, "Tight"], [1, "Soft"], [1.3, "Round"]]],
            ["pace", "Motion", [[0, "None"], [0.7, "Quick"], [1, "Normal"], [1.5, "Slow"]]],
            ["warmth", "Night light", [[5000, "Mild"], [4200, "Warm"], [3400, "Deep"]]],
            ["wallpaperFolder", "Wallpapers", "~/Pictures/Wallpapers"]
        ] },
        { name: "Bar and music", icon: "mic-vocal", rows: [
            ["bar", "Bar", [["always", "Always"], ["aside", "Steps aside"], ["touch", "At the edge"]]],
            ["barLyrics", "Beside the song button", [[false, "Title"], [true, "Lyrics"]]],
            ["lyrics", "Find lyrics online", yes],
            ["scrollStep", "Scroll step, percent", [[1, "1"], [2, "2"], [5, "5"], [10, "10"]]],
            ["levelSeconds", "Show volume for, seconds", [[1, "1"], [1.5, "1.5"], [3, "3"]]]
        ] },
        { name: "Clock and weather", icon: "cloud-sun", rows: [
            ["clock24", "Clock", [[true, "24 h"], [false, "12 h"]]],
            ["weekStart", "Week starts on", [[1, "Monday"], [0, "Sunday"], [6, "Saturday"]]],
            ["fahrenheit", "Temperature", [[false, "°C"], [true, "°F"]]],
            ["city", "City", "Where you are"]
        ] },
        { name: "Idle and lock", icon: "lock", rows: [
            ["lockAfter", "Lock after, minutes", minutes],
            ["darkAfter", "Screen off after", minutes],
            ["suspendAfter", "Suspend after", [[0, "Never"], [10, "10"], [15, "15"], [30, "30"], [60, "60"], [120, "120"]]],
            ["lockOnSleep", "Lock on Suspend", yes],
            ["lockMusic", "Song on the lock screen", yes],
            ["lockCount", "Notification count", yes],
            ["countdown", "Power countdown, seconds", [[3, "3"], [5, "5"], [10, "10"]]]
        ] },
        { name: "Notifications", icon: "bell", rows: [
            ["dnd", "Do not disturb", yes],
            ["toastSeconds", "Stay for, seconds", [[3, "3"], [5, "5"], [8, "8"], [15, "15"]]],
            ["toastCount", "At once", [[1, "1"], [2, "2"], [3, "3"], [4, "4"]]]
        ] },
        { name: "Capture and clipboard", icon: "image", rows: [
            ["recordSound", "Record the sound too", yes],
            ["captureFolder", "Save to", "~/Pictures/Screenshots"],
            ["clipRead", "Search words in images", yes],
            ["clipKeep", "Copies to keep", [[500, "500"], [2000, "2000"], [20000, "20 000"]]]
        ] }
    ]
    property int current: 0
    function turn(by: int) {
        current = (current + by + subjects.length) % subjects.length;
    }

    Panel {
        focus: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.barTop + Theme.barHeight + 8
        width: 790
        height: 424
        Keys.onUpPressed: root.turn(-1)
        Keys.onDownPressed: root.turn(1)

        Track {
            id: here
            radius: Theme.row
            active: true
        }
        Track {
            id: over
            radius: Theme.row
        }
        Column {
            id: list
            x: 16
            y: 20
            width: 210
            Repeater {
                model: root.subjects
                // The row keeps still, for the glass to find. What is in it arrives.
                Item {
                    id: subject
                    required property int index
                    required property var modelData
                    readonly property bool on: root.current === index
                    onOnChanged: if (on) here.resting = this
                    Component.onCompleted: if (on) here.resting = this
                    width: list.width
                    height: 42
                    Arrive {
                        anchors.fill: parent
                        order: subject.index
                        Choice {
                            anchors.fill: parent
                            icon: subject.modelData.icon
                            label: subject.modelData.name
                            current: subject.on
                            onHoveredChanged: over.look(subject, hovered && !subject.on)
                            onClicked: {
                                over.look(subject, false);
                                root.current = subject.index;
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            x: 242
            y: 28
            width: 1
            height: parent.height - 56
            color: Theme.main.line
        }

        Column {
            id: sheet
            x: 262
            y: 20
            width: parent.width - x - 20
            Repeater {
                model: root.subjects[root.current].rows
                Arrive {
                    id: row
                    required property int index
                    required property var modelData
                    readonly property bool free: typeof modelData[2] === "string"
                    order: index
                    width: sheet.width
                    height: 54
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData[1]
                    }
                    Loader {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        sourceComponent: row.free ? words : picks
                    }
                    Component {
                        id: picks
                        Pick {
                            options: row.modelData[2]
                            value: Prefs[row.modelData[0]]
                            onChosen: v => Prefs[row.modelData[0]] = v
                        }
                    }
                    Component {
                        id: words
                        Lens {
                            width: 270
                            height: 36
                            radius: Theme.row
                            active: entry.activeFocus
                            depth: 0.05
                            TextInput {
                                id: entry
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                color: Theme.main.ink
                                selectionColor: Theme.main.blue
                                selectedTextColor: Theme.main.overBlue
                                font.family: Theme.sans
                                font.pixelSize: Theme.text
                                property string key
                                Component.onCompleted: text = Prefs[key = row.modelData[0]]
                                onEditingFinished: keep()
                                Component.onDestruction: keep()     // closed or left without Enter
                                // A path may start at home; the programs that get it do not know "~".
                                function keep() {
                                    const clean = text.trim().replace(/^~(?=\/|$)/, Ui.home).replace(/(.)\/+$/, "$1");
                                    if (Prefs[key] !== clean)
                                        Prefs[key] = clean;
                                }
                                Txt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: entry.text === ""
                                    color: Theme.main.faint
                                    text: row.modelData[2]
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
