import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// Opens from the clock. A clock with two moons for hands, the month, what is playing, what came in.
Item {
    id: root
    readonly property Tone pal: Theme.main

    Component.onCompleted: {
        Weather.refresh();
        [...Notifs.toasts].forEach(n => Notifs.hide(n));
    }

    Panel {
        id: panel
        focus: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.barTop + Theme.barHeight + 8
        width: 1060
        height: 480

        Dial {
            x: 45
            y: 40
            pal: root.pal
        }

        Arrive {
            x: 492
            y: Media.active ? 34 : 100
            width: 252
            height: 262
            order: 2
            Month {
                width: parent.width
                pal: root.pal
            }
        }

        // What is playing.
        Arrive {
            order: 4
            x: 492
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 34
            width: 252
            height: 84
            visible: Media.active

            ClippingRectangle {
                id: cover
                width: 84
                height: 84
                radius: Theme.control
                color: root.pal.hover
                TapHandler { onTapped: Ui.open("music") }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                Icon {
                    anchors.centerIn: parent
                    name: "headphones"
                    size: 24
                    color: root.pal.faint
                }
                Image {
                    anchors.fill: parent
                    source: Media.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(168, 168)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Column {
                anchors.left: cover.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                spacing: 1
                Txt {
                    width: parent.width
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.strong
                    text: Media.player?.trackTitle ?? ""
                }
                Txt {
                    width: parent.width
                    color: root.pal.sub
                    text: Media.player?.trackArtist ?? ""
                }
                Row {
                    topPadding: 8
                    leftPadding: -2
                    spacing: 8
                    IconBtn { icon: "skip-back"; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
                    IconBtn { icon: Media.player?.isPlaying ? "pause" : "play"; on: true; onClicked: Media.player.togglePlaying() }
                    IconBtn { icon: "skip-forward"; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
                }
            }
        }

        Rectangle {
            x: 772
            y: 34
            width: 1
            height: parent.height - 68
            color: root.pal.line
        }

        // What came in.
        Txt {
            x: 796
            y: 36
            font.pixelSize: Theme.large
            font.weight: Font.DemiBold
            text: "Notifications"
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 20
            y: 30
            spacing: 7
            IconBtn {
                size: 15
                icon: Prefs.dnd ? "bell-off" : "bell"
                tint: Prefs.dnd ? root.pal.blue : root.pal.sub
                onClicked: Prefs.dnd = !Prefs.dnd
            }
            IconBtn {
                size: 15
                visible: Notifs.count > 0
                icon: "trash-2"
                tint: root.pal.sub
                onClicked: Notifs.clear()
            }
        }
        ListView {
            id: inbox
            x: 782
            y: 70
            width: 264
            height: parent.height - 84
            clip: true
            model: Notifs.all
            boundsBehavior: Flickable.StopAtBounds
            delegate: Arrive {
                required property int index
                required property Notification modelData
                width: inbox.width
                height: implicitHeight
                order: 4 + Math.min(index, 6)
                NotifCard {
                    width: parent.width
                    lines: 2
                    notif: parent.modelData
                    onClosed: notif.dismiss()
                }
            }
            displaced: Transition { NumberAnimation { property: "y"; duration: Theme.settle; easing.type: Easing.InOutQuad } }
            remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.fade } }
        }
        Txt {
            anchors.centerIn: inbox
            visible: Notifs.count === 0
            color: root.pal.faint
            font.italic: true
            text: Prefs.dnd ? "Do not disturb is on" : "All quiet"
        }
    }
}
