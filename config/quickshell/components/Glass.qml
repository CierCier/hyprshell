import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.theme
import qs.services

// The login card: frosted wash, hairline edge, faint contour lines. Hyprland blurs what is behind it.
Item {
    id: root
    property Tone pal: Theme.main
    property real radius: Theme.card
    property bool contours: Prefs.contours
    property bool shadow: true
    default property alias content: inner.data

    readonly property real density: QsWindow.window?.devicePixelRatio ?? 1
    readonly property point nudge: {
        const at = parent ? Theme.start(parent) : Qt.point(0, 0), on = n => Math.round(n * density) / density - n;
        return Qt.point(on(at.x + x), on(at.y + y));
    }
    transform: Translate { x: root.nudge.x; y: root.nudge.y }

    RectangularShadow {
        anchors.fill: parent
        visible: root.shadow
        radius: root.radius
        blur: 36
        offset.y: 10
        color: Theme.sky.shade
    }
    ClippingRectangle {
        id: inner
        anchors.fill: parent
        radius: root.radius
        color: root.pal.wash

        Image {
            anchors.fill: parent
            visible: root.contours
            source: !root.contours ? "" : root.pal.night ? "../art/topo-night.png" : "../art/topo.png"
            fillMode: Image.PreserveAspectCrop
            opacity: root.pal.night ? 0.28 : 0.34
            asynchronous: true
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 1
        border.color: root.pal.edge
    }
}
