import QtQuick
import qs.theme

// Brings its content in once, in reading order: 0 first. Sizes to its content unless told otherwise.
Item {
    id: root
    property int order: 0
    property real dx: 0
    property real dy: 6
    property real t: 0

    implicitWidth: children[0]?.implicitWidth ?? 0
    implicitHeight: children[0]?.implicitHeight ?? 0
    opacity: Math.min(1, t * 1.2)
    transform: Translate {
        x: root.dx * (1 - root.t)
        y: root.dy * (1 - root.t)
    }

    SequentialAnimation {
        running: true
        PauseAnimation { duration: Math.max(0, (root.order + 1) * Theme.step) }
        NumberAnimation { target: root; property: "t"; to: 1; duration: Theme.move; easing.type: Theme.ease }
    }
}
