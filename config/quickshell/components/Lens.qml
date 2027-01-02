import QtQuick
import qs.theme

// The glass every control is made of. Clear at rest, blue held inside it when active.
// After editing the shader: qsb --qt6 -o shaders/lens.frag.qsb shaders/lens.frag
Item {
    id: root
    property Tone pal: Theme.main
    property real radius: 14
    property bool active: false
    property bool hovered: false
    property bool pressed: false
    property point pointer: Qt.point(width / 2, height / 2)
    property color glow: pal.blue
    property real depth: pal.night ? 0.26 : 0.14    // how much blue the glass holds when active

    scale: pressed ? 0.98 : 1
    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    ShaderEffect {
        readonly property real pad: 9
        readonly property real radius: root.radius
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector2d pointer: Qt.vector2d(root.pointer.x - root.width / 2, root.pointer.y - root.height / 2)
        readonly property real night: root.pal.night ? 1 : 0
        property real hover: root.hovered ? 1 : 0
        property real press: root.pressed ? 1 : 0
        property color tint: Qt.alpha(root.glow, root.active ? root.depth : 0)
        Behavior on hover { NumberAnimation { duration: 180 } }
        Behavior on press { NumberAnimation { duration: 120 } }
        Behavior on tint { ColorAnimation { duration: 240 } }

        anchors.fill: parent
        anchors.margins: -pad
        fragmentShader: "../shaders/lens.frag.qsb"
    }
}
