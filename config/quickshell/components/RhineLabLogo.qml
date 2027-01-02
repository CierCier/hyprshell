import QtQuick
import QtQuick.Shapes
import qs.theme

// Rhine Lab mark, the login screen's vector drawing: one round-capped stroke traced as two circles
// joined by crossing tangents, a + and − inside, and the wordmark. Geometry is in a 500×500 space.
Item {
    id: logoRoot
    width: 400
    height: 200

    property color ink: "black"
    property bool animate: false
    property bool wordmark: true

    // Design-space geometry: loop centres at cx ± half, centreline radius r,
    // stroke width w. The tangents from the crossing touch each circle at
    // angle acos(r / half) from the centre line.
    readonly property real cx: 247.25
    readonly property real cy: 257.75
    readonly property real half: 120.75
    readonly property real r: 82
    readonly property real w: 40
    readonly property real tx: r * r / half                          // tangent point, along x
    readonly property real ty: r * Math.sqrt(1 - (r / half) * (r / half)) // tangent point, along y
    // The stroke starts on the upper-right tangent, short of the right loop.
    readonly property real startAlong: 29.5 / Math.hypot(half - tx, ty)

    // Animation state; the finished mark is 1/1/1/1.
    property real draw: 1
    property real plusIn: 1
    property real minusIn: 1
    property real wordIn: 1

    Component.onCompleted: {
        if (animate) {
            draw = plusIn = minusIn = wordIn = 0;
            intro.start();
        }
    }

    SequentialAnimation {
        id: intro
        readonly property int whole: Theme.long * 2     // the strokes, the signs and the name each take their part of it
        PauseAnimation { duration: intro.whole * 0.08 }
        ParallelAnimation {
            NumberAnimation { target: logoRoot; property: "draw"; to: 1; duration: intro.whole * 0.94; easing.type: Easing.InOutSine }
            SequentialAnimation {
                PauseAnimation { duration: intro.whole * 0.5 }
                NumberAnimation { target: logoRoot; property: "plusIn"; to: 1; duration: Theme.settle; easing.type: Easing.OutCubic }
            }
            SequentialAnimation {
                PauseAnimation { duration: intro.whole * 0.58 }
                NumberAnimation { target: logoRoot; property: "minusIn"; to: 1; duration: Theme.settle; easing.type: Easing.OutCubic }
            }
            SequentialAnimation {
                PauseAnimation { duration: intro.whole * 0.28 }
                NumberAnimation { target: logoRoot; property: "wordIn"; to: 1; duration: intro.whole * 0.72; easing.type: Easing.OutCubic }
            }
        }
    }

    // 500×500 design space, fitted and centred like the old 500×500 images.
    Item {
        id: design
        width: 500
        height: 500
        anchors.centerIn: parent
        scale: Math.min(logoRoot.width, logoRoot.height) / 500

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: logoRoot.ink
                strokeWidth: logoRoot.w
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                trim.end: logoRoot.draw

                // Start on the upper-right tangent, run down through the crossing.
                startX: logoRoot.cx + (logoRoot.half - logoRoot.tx) * logoRoot.startAlong
                startY: logoRoot.cy - logoRoot.ty * logoRoot.startAlong
                PathLine {
                    x: logoRoot.cx - logoRoot.half + logoRoot.tx
                    y: logoRoot.cy + logoRoot.ty
                }
                // Left loop, the long way round through the bottom.
                PathArc {
                    x: logoRoot.cx - logoRoot.half + logoRoot.tx
                    y: logoRoot.cy - logoRoot.ty
                    radiusX: logoRoot.r
                    radiusY: logoRoot.r
                    useLargeArc: true
                    direction: PathArc.Clockwise
                }
                // Back through the crossing.
                PathLine {
                    x: logoRoot.cx + logoRoot.half - logoRoot.tx
                    y: logoRoot.cy + logoRoot.ty
                }
                // Right loop, ending at its upper-left tangent.
                PathArc {
                    x: logoRoot.cx + logoRoot.half - logoRoot.tx
                    y: logoRoot.cy - logoRoot.ty
                    radiusX: logoRoot.r
                    radiusY: logoRoot.r
                    useLargeArc: true
                    direction: PathArc.Counterclockwise
                }
            }

            // +
            ShapePath {
                id: plus
                readonly property real s: 25 * logoRoot.plusIn
                readonly property real ox: logoRoot.cx - logoRoot.half
                strokeColor: logoRoot.ink
                strokeWidth: 20
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: ox - s
                startY: logoRoot.cy
                PathLine { x: plus.ox + plus.s; y: logoRoot.cy }
                PathMove { x: plus.ox; y: logoRoot.cy - plus.s }
                PathLine { x: plus.ox; y: logoRoot.cy + plus.s }
            }

            // −
            ShapePath {
                id: minus
                readonly property real s: 25 * logoRoot.minusIn
                readonly property real ox: logoRoot.cx + logoRoot.half
                strokeColor: logoRoot.ink
                strokeWidth: 20
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                startX: ox - s
                startY: logoRoot.cy
                PathLine { x: minus.ox + minus.s; y: logoRoot.cy }
            }
        }

        // Wordmark, spreading from tight to its full letter spacing.
        Text {
            visible: logoRoot.wordmark
            readonly property real spacing: 10 + 21 * logoRoot.wordIn
            anchors.horizontalCenter: parent.horizontalCenter
            y: 383
            // letterSpacing also trails the last glyph; pad the left to stay centred.
            leftPadding: spacing
            text: "RHINE·LAB"
            color: logoRoot.ink
            opacity: logoRoot.wordIn
            font.family: Theme.serif
            font.weight: Font.DemiBold
            font.pixelSize: 26
            font.letterSpacing: spacing
            renderType: Text.CurveRendering
        }
    }
}
