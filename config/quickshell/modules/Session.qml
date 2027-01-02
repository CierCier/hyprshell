import QtQuick
import QtQuick.Shapes
import qs.theme
import qs.services
import qs.components

// Goodnight. The login screen's sky and letters come back, with the ways out strung along the horizon.
// Keys and countdowns match the Noctalia session menu: 1 log out, 2 shut down, 3 reboot, 4 suspend; 5 locks.
Item {
    id: root
    readonly property Tone pal: Tone { night: false }
    readonly property var ways: [
        { name: "Log out", icon: "log-out", wait: 0, run: () => Ui.dispatch("hl.dsp.exit()", "exit") },
        { name: "Shut down", icon: "power", wait: Prefs.countdown, run: () => Ui.run(["systemctl", "poweroff"]) },
        { name: "Reboot", icon: "rotate-cw", wait: Prefs.countdown, run: () => Ui.run(["systemctl", "reboot"]) },
        { name: "Suspend", icon: "moon-star", wait: Prefs.countdown, run: () => Lock.suspend() },
        { name: "Lock", icon: "lock-keyhole", wait: 0, run: () => Lock.lock() }
    ]
    property int current: 1
    property int armed: -1
    property real remaining: 0

    function choose(i: int) {
        current = i;
        if (armed === i || ways[i].wait === 0) {
            finish(i);
            return;
        }
        armed = i;
        burn.from = ways[i].wait;
        burn.duration = ways[i].wait * 1000;
        burn.restart();
    }
    function finish(i: int) {
        ways[i].run();      // first, so the lock sees this screen and waits for it to go before it takes its picture
        Ui.close();
    }
    function spare() {
        if (armed < 0)
            Ui.close();
        burn.stop();
        armed = -1;
    }
    Connections {
        target: Ui
        function onPanelChanged() {
            burn.stop();
            root.armed = -1;
        }
    }
    NumberAnimation {
        id: burn
        target: root
        property: "remaining"
        to: 0
        onFinished: if (root.armed >= 0) root.finish(root.armed)
    }

    focus: true
    Keys.onPressed: e => {
        e.accepted = true;
        // A held key repeats, and a repeat must never confirm a shutdown.
        if (e.isAutoRepeat)
            return;
        if (e.key >= Qt.Key_1 && e.key <= Qt.Key_5)
            choose(e.key - Qt.Key_1);
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab)
            current = (current + 4) % 5;
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab)
            current = (current + 1) % 5;
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
            choose(current);
        else if (e.key === Qt.Key_Escape)
            spare();
        else
            e.accepted = false;
    }

    Backdrop { anchors.fill: parent }
    MouseArea {
        anchors.fill: parent
        onClicked: root.spare()
    }

    RhineLabLogo {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.28 - height / 2 - 4   // the mark sits where the chart lines meet
        width: 400
        height: 230
        ink: root.pal.ink
        animate: true
    }

    // The horizon.
    Item {
        id: arc
        anchors.fill: parent
        property real drawn: 0
        NumberAnimation on drawn { to: 1; duration: Theme.long }
        function spot(i: real): point {
            const t = (i - 2) / 2;
            return Qt.point(width / 2 + t * Math.min(430, width * 0.3), height * 0.59 + t * t * 46);
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: arc.drawn
            ShapePath {
                strokeColor: Theme.sky.chart
                strokeWidth: 1
                fillColor: "transparent"
                // Stops at each way out, so nothing runs behind the clear glass.
                PathMultiline {
                    paths: Array.from({ length: 6 }, (_, gap) => Array.from({ length: 121 }, (_, i) => arc.spot(gap - 1 + i / 120)).filter(p => root.ways.every((_, n) => {
                        const at = arc.spot(n);
                        return Math.hypot(p.x - at.x, p.y - at.y) > 44;
                    })))
                }
            }
        }
        Repeater {
            model: root.ways
            Arrive {
                id: way
                order: Math.abs(index - root.current)    // outward from the one already chosen
                dx: Math.sign(root.current - index) * 6
                dy: 0
                required property int index
                required property var modelData
                readonly property bool here: root.current === index
                readonly property bool burning: root.armed === index
                readonly property point at: arc.spot(index)
                x: at.x - width / 2
                y: at.y - 42
                width: 120
                height: 130
                // While one is counting down, the others step back.
                scale: root.armed >= 0 && !burning ? 0.97 : 1
                Behavior on scale { Glide {} }

                Item {
                    id: node
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 84
                    height: 84
                    // Too far apart to travel between, so the glass fades out of one and into the next.
                    Lens {
                        anchors.fill: parent
                        radius: width / 2
                        pal: root.pal
                        active: true
                        hovered: true
                        depth: root.armed >= 0 ? 0.24 : 0.16
                        opacity: way.here ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: Theme.fade } }
                    }
                    Lens {
                        anchors.fill: parent
                        anchors.margins: 7
                        radius: width / 2
                        pal: root.pal
                        pressed: over.pressed
                        opacity: way.here ? 0 : 1
                        Behavior on opacity { NumberAnimation { duration: Theme.fade } }
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: !way.burning
                        name: way.modelData.icon
                        size: 28
                        color: way.here ? root.pal.blue : root.pal.ink
                    }
                    Num {
                        anchors.centerIn: parent
                        visible: way.burning
                        font.pixelSize: Theme.display
                        font.weight: Font.Normal
                        color: root.pal.blue
                        text: Math.ceil(root.remaining)
                    }
                }
                // Time left before it happens.
                Shape {
                    visible: way.burning
                    anchors.centerIn: node
                    width: 104
                    height: 104
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: root.pal.blue
                        strokeWidth: 2
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc {
                            centerX: 52
                            centerY: 52
                            radiusX: 50
                            radiusY: 50
                            startAngle: -90
                            sweepAngle: 360 * root.remaining / 5
                        }
                    }
                }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 98
                    font.pixelSize: Theme.large
                    font.weight: way.here ? Font.DemiBold : Font.Normal
                    color: root.pal.ink
                    text: way.modelData.name
                }
                Num {
                    x: 103
                    y: -2
                    font.pixelSize: Theme.large
                    visible: !way.burning
                    color: way.here ? root.pal.blue : root.pal.sub
                    text: way.index + 1
                }
                MouseArea {
                    id: over
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: if (root.armed < 0) root.current = way.index
                    onClicked: root.choose(way.index)
                }
            }
        }
    }

    Txt {
        x: Math.max(48, parent.width * 0.05)
        y: parent.height - 30 - height
        opacity: 0
        SequentialAnimation on opacity {
            PauseAnimation { duration: Theme.long }
            NumberAnimation { to: 1; duration: Theme.long }
        }
        font.pixelSize: Theme.lead
        font.italic: true
        color: root.pal.sub
        text: "Well then, goodnight, Terra. Good night, universe."
    }
}
