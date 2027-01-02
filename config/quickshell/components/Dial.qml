import QtQuick
import QtQuick.Shapes
import qs.theme
import qs.services

// A clock with two moons for hands.
Item {
    id: dial
    property Tone pal: Theme.main
    width: 400
    height: 400
    readonly property real c: width / 2
    readonly property real ring: 184      // the minute moon
    readonly property real orbit: 147     // the hour moon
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
    function phase(turn: real): real {      // in steps, as each one paints the moon again
        return Math.round(turn * 360) / 360;
    }

    function on(r: real, turn: real): point {
        const a = turn * 2 * Math.PI;
        return Qt.point(c + Math.sin(a) * r, c - Math.cos(a) * r);
    }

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
            // Both rings have twelve marks alike for the hours, and small ones alike between.
            // Outside, a tick for each minute, clear of the line that fills.
            for (let i = 0; i < 60; i++) {
                const a = i / 60 * Math.PI * 2, from = dial.ring - 6, to = from - (i % 5 === 0 ? 10 : 3);
                g.beginPath();
                g.moveTo(c + Math.sin(a) * from, c - Math.cos(a) * from);
                g.lineTo(c + Math.sin(a) * to, c - Math.cos(a) * to);
                g.stroke();
            }
            // Inside, the orbit of the hour moon: a dot for every five minutes.
            for (let i = 0; i < 144; i++) {
                const a = i / 144 * Math.PI * 2;
                g.beginPath();
                g.arc(c + Math.sin(a) * dial.orbit, c - Math.cos(a) * dial.orbit, i % 12 === 0 ? 2 : 0.8, 0, Math.PI * 2);
                g.fill();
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
    // Each goes through its phases on the way round: new at twelve, full at six.
    Moon {
        readonly property point at: dial.on(dial.ring, dial.minuteTurn)
        x: at.x - width / 2
        y: at.y - height / 2
        width: 26
        height: 26
        phase: dial.phase(dial.minuteTurn)
        rim: dial.pal.blue
    }
    Moon {
        readonly property point at: dial.on(dial.orbit, dial.hourTurn)
        x: at.x - width / 2
        y: at.y - height / 2
        width: 42
        height: 42
        phase: dial.phase(dial.hourTurn)
        rim: dial.pal.night ? dial.pal.faint : Theme.sky.moonDark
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
                color: dial.pal.faint
                text: Clock.moonName
            }
            Icon {
                visible: Weather.temperature !== ""
                anchors.verticalCenter: parent.verticalCenter
                name: Weather.icon
                size: 14
                color: dial.pal.faint
            }
            Txt {
                visible: text !== ""
                font.pixelSize: Theme.small
                color: dial.pal.faint
                text: Weather.temperature
            }
        }
    }
}
