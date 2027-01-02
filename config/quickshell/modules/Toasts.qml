import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.components

// Notifications fade in top right, under the bar. The bell keeps them afterwards.
PanelWindow {
    id: root
    screen: Ui.screen
    visible: Notifs.toasts.length > 0 || linger.running
    anchors { top: true; right: true }
    margins { top: Theme.barTop + Theme.barHeight + 2; right: 8 }
    implicitWidth: 396
    implicitHeight: 560
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rhine-toasts"
    mask: Region {
        x: list.x
        y: list.y
        width: list.width
        height: Math.min(list.height, list.contentHeight)
    }

    // Keeps the surface while the last one leaves.
    Timer { id: linger; interval: Theme.fade + 150 }
    Connections {
        target: Notifs
        function onToastsChanged() { linger.restart(); }
    }

    ListView {
        id: list
        x: 12
        y: 8
        width: 372
        height: parent.height - 8
        spacing: 10
        interactive: false
        model: ScriptModel { values: [...Notifs.toasts] }

        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: Theme.settle; easing.type: Easing.InOutQuad }
        }
        remove: Transition {
            id: going
            NumberAnimation { property: "y"; to: going.ViewTransition.item.y - 6; duration: Theme.fade; easing.type: Easing.InQuad }
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.fade }
        }

        delegate: Item {
            id: toast
            required property Notification modelData
            width: 372
            height: card.height

            // Brings itself in: the list animates nothing while its window is only just appearing.
            property real t: 0
            SequentialAnimation {
                running: true
                PauseAnimation { duration: Notifs.toasts.length > 1 ? Theme.fade : Theme.step }     // the others make room first
                NumberAnimation { target: toast; property: "t"; to: 1; duration: Theme.move; easing.type: Theme.ease }
            }

            // Keeps the notification readable until the toast has gone.
            RetainableLock {
                object: toast.modelData
                locked: true
            }
            Glass {
                x: 10 * (1 - toast.t)
                width: parent.width
                height: parent.height
                opacity: toast.t
                contours: false
                radius: Theme.card
                NotifCard {
                    id: card
                    width: parent.width
                    notif: toast.modelData
                    onClosed: toast.modelData.dismiss()
                }
            }
            HoverHandler { id: over }
            Timer {
                // Critical ones, and ones sent with no timeout, wait for you.
                readonly property int shortest: 2000     // some senders ask for a blink
                running: !over.hovered && toast.modelData.urgency !== NotificationUrgency.Critical && toast.modelData.expireTimeout !== 0
                interval: toast.modelData.expireTimeout > 0 ? Math.max(shortest, toast.modelData.expireTimeout) : Prefs.toastSeconds * 1000
                onTriggered: Notifs.hide(toast.modelData)
            }
        }
    }
}
