import QtQuick
import Quickshell.Services.UPower
import qs.theme

Item {
    id: root
    property Tone pal: Theme.main
    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool present: device?.isPresent ?? false
    readonly property real level: device?.percentage ?? 0
    readonly property bool charging: !UPower.onBattery
    readonly property bool low: level < 0.15 && !charging
    readonly property color tint: low ? pal.alert : pal.ink

    implicitWidth: 24
    implicitHeight: 12

    Rectangle {
        width: 21
        height: 12
        radius: 4
        color: "transparent"
        border.width: 1.3
        border.color: root.tint
        Rectangle {
            x: 2.8
            y: 2.8
            width: Math.max(2, (parent.width - 5.6) * root.level)
            height: parent.height - 5.6
            radius: 1.6
            color: root.charging ? root.pal.blue : root.tint
        }
    }
    Rectangle {
        x: 22
        anchors.verticalCenter: parent.verticalCenter
        width: 1.5
        height: 5
        radius: 1
        color: root.tint
    }
}
