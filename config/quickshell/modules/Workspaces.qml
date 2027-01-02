import QtQuick
import QtQuick.Shapes
import Quickshell.Hyprland
import qs.theme
import qs.services
import qs.components

// Workspaces as a constellation: a star per workspace, filled where windows live, ringed where you are.
Item {
    id: root
    required property Tone pal
    required property HyprlandMonitor monitor

    readonly property int current: monitor?.activeWorkspace?.id ?? 1
    readonly property int count: {
        const ids = Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0 && id <= 10);
        return Math.max(5, ...ids);
    }
    readonly property real gap: 22
    // Fixed heights, so the constellation keeps its shape.
    readonly property list<real> drift: [3, -4, 1, -5, 4, -2, 3, -4, 2, -3]

    function spot(i: int): point {
        return Qt.point(12 + i * gap, height / 2 + drift[i % 10]);
    }

    implicitWidth: 24 + (count - 1) * gap
    implicitHeight: 32

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.pal.faint
            strokeWidth: 0.8
            fillColor: "transparent"
            PathPolyline {
                path: Array.from({ length: root.count }, (_, i) => root.spot(i))
            }
        }
    }
    Repeater {
        model: root.count
        Item {
            id: star
            required property int index
            readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(w => w.id === index + 1) ?? null
            readonly property bool here: root.current === index + 1
            readonly property bool lived: (workspace?.toplevels.values.length ?? 0) > 0
            readonly property bool urgent: workspace?.urgent ?? false
            x: root.spot(index).x - width / 2
            width: root.gap
            height: root.height

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.spot(star.index).y - height / 2
                width: star.here ? 8 : star.lived ? 7 : 5
                height: width
                radius: width / 2
                color: star.urgent ? root.pal.alert : star.here ? root.pal.blue : star.lived ? root.pal.ink : root.pal.night ? "#1a2133" : "#e6eaf3"
                border.width: star.here || star.lived ? 0 : 1
                border.color: root.pal.faint
                Behavior on width { Glide { duration: Theme.fade } }
                Behavior on color { ColorAnimation { duration: Theme.quick } }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.focusWorkspace(star.index + 1)
            }
        }
    }
    // The survey ring travels from star to star.
    Rectangle {
        readonly property point at: root.spot(Math.max(0, Math.min(root.count, root.current) - 1))
        x: at.x - width / 2
        y: at.y - height / 2
        width: 17
        height: 17
        radius: width / 2
        color: "transparent"
        border.width: 1.2
        border.color: root.pal.blue
        Lens {
            anchors.fill: parent
            pal: root.pal
            radius: width / 2
            active: true
        }
        Behavior on x { Glide { duration: Theme.settle } }
        Behavior on y { Glide { duration: Theme.settle } }
    }
    WheelHandler {
        onWheel: w => Ui.focusWorkspace(w.angleDelta.y > 0 ? "e-1" : "e+1")
    }
}
