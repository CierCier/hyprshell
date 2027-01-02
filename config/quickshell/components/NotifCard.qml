import QtQuick
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.theme
import qs.services

// One notification, in a toast or in the observatory. Click runs its default action.
Item {
    id: root
    required property Notification notif
    property int lines: 3
    signal closed

    readonly property string picture: notif ? Notifs.icon(notif) : ""
    readonly property var buttons: notif ? notif.actions.filter(a => a.identifier !== "default" && a.text) : []
    // Added up here, not read from the column, which settles a frame late and would leave toasts overlapping.
    implicitHeight: Math.max(36, head.implicitHeight + (words.visible ? words.implicitHeight + 2 : 0) + (buttons.length > 0 ? 38 : 0)) + 26

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => {
            const main = root.notif.actions.find(a => a.identifier === "default");
            if (e.button === Qt.LeftButton && main)
                main.invoke();
            else
                root.closed();
        }
    }
    ClippingRectangle {
        id: thumb
        x: 14
        y: 13
        width: 36
        height: 36
        radius: Theme.chip
        color: root.picture ? "transparent" : Theme.main.hover
        Image {
            anchors.fill: parent
            visible: root.picture !== ""
            source: root.picture
            sourceSize: Qt.size(72, 72)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Icon {
            anchors.centerIn: parent
            visible: root.picture === ""
            name: "bell"
            color: Theme.main.blue
        }
    }
    Column {
        id: body
        anchors.left: thumb.right
        anchors.leftMargin: 12
        anchors.right: close.left
        anchors.rightMargin: 4
        y: 13
        spacing: 2
        Txt {
            id: head
            width: parent.width
            font.weight: Font.DemiBold
            color: root.notif?.urgency === NotificationUrgency.Critical ? Theme.main.alert : Theme.main.ink
            text: root.notif?.summary ?? ""
        }
        Txt {
            id: words
            width: parent.width
            visible: text !== ""
            color: Theme.main.sub
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            maximumLineCount: root.lines
            lineHeight: 1.1
            text: root.notif ? Notifs.body(root.notif) : ""
        }
        Row {
            visible: root.buttons.length > 0
            topPadding: 8
            spacing: 8
            Repeater {
                model: root.buttons
                Lens {
                    id: action
                    required property NotificationAction modelData
                    width: Math.min(140, label.implicitWidth + 24)
                    height: 28
                    radius: Theme.chip
                    active: true
                    depth: 0.1
                    hovered: press.containsMouse
                    pressed: press.pressed
                    pointer: Qt.point(press.mouseX, press.mouseY)
                    Txt {
                        id: label
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, 116)
                        font.pixelSize: Theme.small
                        font.weight: Font.Medium
                        color: Theme.main.blue
                        text: action.modelData.text
                    }
                    MouseArea {
                        id: press
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: action.modelData.invoke()
                    }
                }
            }
        }
    }
    IconBtn {
        id: close
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 8
        size: 13
        quiet: true
        icon: "x"
        tint: Theme.main.faint
        onClicked: root.closed()
    }
}
