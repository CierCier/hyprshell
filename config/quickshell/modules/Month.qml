import QtQuick
import qs.theme
import qs.services
import qs.components

Item {
    id: root
    required property Tone pal
    property int offset: 0
    readonly property date first: new Date(Clock.now.getFullYear(), Clock.now.getMonth() + offset, 1)
    readonly property int lead: (first.getDay() + 6) % 7    // Monday first
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property real cell: width / 7

    implicitHeight: 262

    Num {
        id: title
        font.pixelSize: 23
        text: Qt.formatDate(root.first, root.offset === 0 ? "MMMM" : "MMMM yyyy")
        MouseArea {
            anchors.fill: parent
            onClicked: root.offset = 0
        }
    }
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: title.verticalCenter
        spacing: 7
        IconBtn { icon: "chevron-left"; tint: root.pal.sub; onClicked: root.offset-- }
        IconBtn { icon: "chevron-right"; tint: root.pal.sub; onClicked: root.offset++ }
    }
    Repeater {
        model: ["M", "T", "W", "T", "F", "S", "S"]
        Txt {
            required property int index
            required property string modelData
            x: index * root.cell
            y: 44
            width: root.cell
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 11
            color: root.pal.faint
            text: modelData
        }
    }
    Repeater {
        model: root.days
        Item {
            required property int index
            readonly property bool today: root.offset === 0 && index + 1 === Clock.now.getDate()
            x: (index + root.lead) % 7 * root.cell
            y: 66 + Math.floor((index + root.lead) / 7) * 32
            width: root.cell
            height: 32
            Lens {
                anchors.centerIn: parent
                visible: parent.today
                width: 28
                height: 28
                pal: root.pal
                active: true
            }
            Txt {
                anchors.centerIn: parent
                color: parent.today ? root.pal.blue : (parent.index + root.lead) % 7 > 4 ? root.pal.faint : root.pal.ink
                font.weight: parent.today ? Font.DemiBold : Font.Normal
                text: parent.index + 1
            }
        }
    }
    WheelHandler {
        onWheel: w => root.offset += w.angleDelta.y > 0 ? -1 : 1
    }
}
