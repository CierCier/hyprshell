import QtQuick
import Quickshell
import qs.theme

// A level drawn as the star chart's tick ruler: blue up to the value, with a star on a pin as the handle.
Item {
    id: root
    property Tone pal: Theme.main
    property real value: 0
    property bool dim: false
    property bool interactive: true
    signal moved(real value)

    readonly property int ticks: 41
    // Ticks keep to whole pixels of the screen, or a scale like 1.2 makes some of them bolder than others.
    readonly property real density: QsWindow.window?.devicePixelRatio ?? 1
    readonly property real start: Theme.start(root).x
    readonly property real stroke: Math.max(1, Math.round(density)) / density
    readonly property real span: width - 14
    property int order: 0
    property real sweep: interactive ? 0.95 : 1     // settles the last little way on opening
    property real shown: Math.max(0, Math.min(1, value)) * sweep
    Behavior on shown { enabled: !root.interactive; Glide { duration: Theme.quick } }

    implicitHeight: 24

    Repeater {
        model: root.ticks
        Rectangle {
            required property int index
            readonly property real at: index / (root.ticks - 1)
            x: Math.round((root.start + 7 + at * root.span) * root.density) / root.density - root.start
            y: 4
            width: root.stroke
            height: index % 10 === 0 ? 16 : index % 5 === 0 ? 8 : 4
            color: !root.dim && at <= root.shown + 0.001 ? root.pal.blue : root.pal.faint
            opacity: !root.dim && at <= root.shown + 0.001 ? 1 : 0.45
        }
    }
    // Where it stands. As fine as the ticks; the star on top is what you take hold of.
    Item {
        id: pin
        readonly property bool held: grip.containsMouse || grip.pressed
        x: Math.round((root.start + 7 + root.shown * root.span) * root.density) / root.density - root.start
        Rectangle {
            y: -2
            width: root.stroke
            height: 24
            color: root.dim ? root.pal.faint : root.pal.blue
        }
        Rectangle {
            x: (root.stroke - width) / 2
            y: -5
            width: 6
            height: 6
            radius: width / 2
            color: root.dim ? root.pal.faint : root.pal.blue
            scale: pin.held ? 1.3 : 1
            Behavior on scale { NumberAnimation { duration: Theme.quick } }
        }
    }
    SequentialAnimation {
        running: root.interactive
        PauseAnimation { duration: (root.order + 2) * Theme.step }
        NumberAnimation { target: root; property: "sweep"; to: 1; duration: Theme.settle; easing.type: Theme.ease }
    }
    MouseArea {
        id: grip
        hoverEnabled: true
        anchors.fill: parent
        anchors.margins: -6
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        function at(x) {
            root.moved(Math.max(0, Math.min(1, (x - 13) / root.span)));
        }
        onPressed: e => at(e.x)
        onPositionChanged: e => { if (pressed) at(e.x) }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + w.angleDelta.y / 120 * 0.02)))
    }
}
