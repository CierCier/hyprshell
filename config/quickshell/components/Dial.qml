import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.theme
import qs.services
import "hands.js" as Hands

// A clock: Mostima's Lock and Key for hands, and the time over them in figures.
Item {
    id: dial
    property Tone pal: Theme.main
    width: 400
    height: 400
    readonly property real c: width / 2
    readonly property real ring: 184
    // The hands stand where the time is, to the second, and creep round with it. No easing: a step is less
    // than a tenth of a pixel.
    property real hours: Clock.hours()
    Timer {
        running: dial.visible && !Idle.dark
        interval: Theme.second / 4
        repeat: true
        triggeredOnStart: true
        onTriggered: dial.hours = Clock.hours()
    }
    readonly property real minuteTurn: hours % 1
    readonly property real hourTurn: hours / 12 % 1

    Canvas {
        id: chart
        anchors.fill: parent
        readonly property color ink: dial.pal.ink
        onInkChanged: requestPaint()
        onPaint: {
            const g = getContext("2d");
            g.reset();
            const c = dial.c;
            g.strokeStyle = g.fillStyle = ink;
            g.lineWidth = 1.5;      // any finer and the slanted ticks look lighter than the upright ones
            g.lineCap = "round";
            g.globalAlpha = 0.5;
            // A tick for each minute, clear of the line that fills. Twelve alike for the hours, the rest alike between.
            for (let i = 0; i < 60; i++) {
                const a = i / 60 * Math.PI * 2, from = dial.ring - 6, to = from - (i % 5 === 0 ? 10 : 3);
                g.beginPath();
                g.moveTo(c + Math.sin(a) * from, c - Math.cos(a) * from);
                g.lineTo(c + Math.sin(a) * to, c - Math.cos(a) * to);
                g.stroke();
            }
        }
    }
    // The part of the hour already spent.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: dial.pal.blue
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: dial.c
                centerY: dial.c
                radiusX: dial.ring
                radiusY: dial.ring
                startAngle: -90
                sweepAngle: 360 * dial.minuteTurn
            }
        }
    }
    // The hands, thinned where the time and the date lie over them.
    Item {
        id: hands
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Hand {
            ink: dial.pal.ink
            rotation: 360 * dial.hourTurn
            outline: Hands.key
        }
        Hand {
            ink: dial.pal.ink
            rotation: 360 * dial.minuteTurn
            outline: Hands.lock
        }
    }
    Item {
        id: veil
        anchors.fill: parent
        visible: false
        layer.enabled: true
        RectangularShadow {
            id: overTime
            x: digits.x
            y: digits.y + digits.height * 0.2
            width: digits.width
            height: digits.height * 0.6
            radius: Theme.control
            blur: 24
            color: Qt.rgba(1, 1, 1, 0.8)
        }
        RectangularShadow {
            x: words.x
            y: overTime.y + overTime.height
            width: words.width
            height: words.y + words.height + 6 - y
            radius: Theme.control
            blur: 24
            color: overTime.color
        }
    }
    MultiEffect {
        anchors.fill: parent
        source: hands
        opacity: 0.75
        maskEnabled: true
        maskInverted: true
        maskSource: veil
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }
    Num {
        id: digits
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -8
        font.pixelSize: Theme.clock
        font.weight: Font.Normal
        text: Clock.time
    }
    Column {
        id: words
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: digits.bottom
        anchors.topMargin: -6
        spacing: 3
        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            font.italic: true
            font.pixelSize: Theme.large
            color: dial.pal.sub
            text: Qt.formatDate(Clock.now, "dddd, d MMMM")
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Txt {
                font.pixelSize: Theme.small
                color: dial.pal.sub
                text: Clock.moonName
            }
            Icon {
                visible: Weather.temperature !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: Weather.icon
                size: 14
                color: dial.pal.sub
            }
            Txt {
                visible: text !== ""
                font.pixelSize: Theme.small
                color: dial.pal.sub
                text: Weather.temperature
            }
        }
    }
}
