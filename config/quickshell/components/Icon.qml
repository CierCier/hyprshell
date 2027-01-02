import QtQuick
import QtQuick.Shapes
import "icons.js" as Icons

// A Lucide outline by name, drawn as a vector so it takes any colour and size.
Item {
    id: root
    property string name
    property color color: "black"
    property real size: 16
    property real stroke: 1.5   // on-screen line width

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.stroke * 24 / root.size
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: Icons.paths[root.name] ?? "" }
        }
    }
}
