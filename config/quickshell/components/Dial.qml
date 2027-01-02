import QtQuick
import QtQuick.Shapes
import qs.theme
import qs.services

// A clock with two moons for hands.
Item {
    id: dial
    property Tone pal: Theme.main
    // On opening both hands settle the last little way to now.
    property real sweep: 0
    SequentialAnimation {
        running: true
        PauseAnimation { duration: Theme.touch * Theme.step }
        NumberAnimation { target: dial; property: "sweep"; to: 1; duration: Theme.long; easing.type: Easing.OutCubic }
    }
    width: 400
    height: 400
    readonly property real c: width / 2
    readonly property real ring: 184      // the minute moon
    readonly property real orbit: 147     // the hour moon
    property real hours: Clock.hours
    Behavior on hours { Glide { duration: Theme.drift } }
    readonly property real behind: 0.03 * (1 - sweep)
    readonly property real minuteTurn: (hours % 1 - behind + 1) % 1
    readonly property real hourTurn: (hours / 12 % 1 - behind + 1) % 1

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
            g.lineWidth = 1;
            // Minutes, longer on the hours, longest on the quarters.
            for (let i = 0; i < 60; i++) {
                const a = i / 60 * Math.PI * 2, len = i % 15 === 0 ? 14 : i % 5 === 0 ? 8 : 3;
                g.globalAlpha = i % 5 === 0 ? 0.75 : 0.35;
                g.beginPath();
                g.moveTo(c + Math.sin(a) * dial.ring, c - Math.cos(a) * dial.ring);
                g.lineTo(c + Math.sin(a) * (dial.ring - len), c - Math.cos(a) * (dial.ring - len));
                g.stroke();
            }
            // The dotted orbit from the login screen.
            g.globalAlpha = 0.5;
            for (let i = 0; i < 180; i++) {
                if (i % 30 > 22)
                    continue;
                const a = i / 180 * Math.PI * 2;
                g.beginPath();
                g.arc(c + Math.cos(a) * dial.orbit, c + Math.sin(a) * dial.orbit, i % 15 === 0 ? 1.7 : 0.9, 0, Math.PI * 2);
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
                sweepAngle: 360 * Math.max(0, dial.hours % 1 - dial.behind)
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
        phase: dial.minuteTurn
        rim: dial.pal.blue
    }
    Moon {
        readonly property point at: dial.on(dial.orbit, dial.hourTurn)
        x: at.x - width / 2
        y: at.y - height / 2
        width: 42
        height: 42
        phase: dial.hourTurn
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
