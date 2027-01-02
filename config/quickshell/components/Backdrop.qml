import QtQuick
import qs.theme

// The login screen's lock view: the blurred sky, its star-chart rig and the scattered capitals.
Item {
    id: backdrop
    property real hollow: 0     // radius of the clear space the lines leave in the middle
    readonly property color ink: Theme.sky.ink
    readonly property color blue: Theme.sky.blue
    readonly property color ghost: Theme.sky.ghost

    Image {
        anchors.fill: parent
        source: "../art/sky-blur.jpg"
        fillMode: Image.PreserveAspectCrop
    }
    // Lifts the figure so dark text reads over her.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.34; color: Qt.alpha(Theme.sky.paper, 0) }
            GradientStop { position: 0.6; color: Qt.alpha(Theme.sky.paper, 0.6) }
        }
    }

    Item {
        anchors.fill: parent

    // The rig: constellation nodes joined by hairlines, construction circles,
    // crosshairs and a tick ruler.
    Canvas {
        id: rig
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const g = getContext("2d");
            g.reset();
            const W = width, H = height;
            const line = "rgba(20, 30, 80, 0.38)";
            // Nodes as fractions of the frame, with circle radii in px.
            const nodes = [[0.06, 0.62, 0], [0.24, 0.44, 22], [0.33, 0.36, 46], [0.5, 0.28, 0], [0.64, 0.47, 30], [0.71, 0.43, 14], [0.95, 0.31, 0]];
            const edges = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6]];
            g.lineWidth = 1;
            g.strokeStyle = line;
            for (const [a, b] of edges) {
                g.beginPath();
                g.moveTo(nodes[a][0] * W, nodes[a][1] * H);
                g.lineTo(nodes[b][0] * W, nodes[b][1] * H);
                g.stroke();
            }
            for (const [x, y, r] of nodes) {
                if (r === 0)
                    continue;
                g.beginPath();
                g.arc(x * W, y * H, r, 0, Math.PI * 2);
                g.stroke();
                g.beginPath();
                g.arc(x * W, y * H, 2.5, 0, Math.PI * 2);
                g.fillStyle = "rgba(61, 71, 99, 0.8)";
                g.fill();
            }
            // Long diagonal guides that run off the frame.
            g.strokeStyle = "rgba(20, 30, 80, 0.22)";
            for (const [x0, y0, x1, y1] of [[-0.05, 0.86, 0.42, 0.2], [0.58, 0.05, 1.05, 0.58], [0.0, 0.3, 0.5, 0.95]]) {
                g.beginPath();
                g.moveTo(x0 * W, y0 * H);
                g.lineTo(x1 * W, y1 * H);
                g.stroke();
            }
            // Crosshairs.
            g.strokeStyle = "rgba(130, 150, 205, 0.6)";
            for (const [x, y] of [[0.3, 0.2]]) {
                g.beginPath();
                g.moveTo(x * W - 18, y * H);
                g.lineTo(x * W + 18, y * H);
                g.moveTo(x * W, y * H - 18);
                g.lineTo(x * W, y * H + 18);
                g.stroke();
            }
            // Tick ruler near the floor line.
            g.strokeStyle = "rgba(20, 30, 80, 0.45)";
            const ry = H * 0.83;
            for (let x = W * 0.1, i = 0; x < W * 0.9; x += W * 0.04, i++) {
                g.beginPath();
                g.moveTo(x, ry);
                g.lineTo(x, ry + (i % 5 === 0 ? 16 : 7));
                g.stroke();
            }
            // Vertical ruler on the right.
            const rx = W * 0.665;
            g.beginPath();
            g.moveTo(rx, H * 0.02);
            g.lineTo(rx, H * 0.24);
            g.stroke();
            for (let y = H * 0.04; y < H * 0.24; y += H * 0.03) {
                g.beginPath();
                g.moveTo(rx - 5, y);
                g.lineTo(rx + 5, y);
                g.stroke();
            }
            g.globalCompositeOperation = "destination-out";
            g.fillStyle = "black";
            g.beginPath();
            g.arc(W / 2, H / 2, backdrop.hollow, 0, Math.PI * 2);
            g.fill();
        }
    }

    }

    // Scattered capitals: A N N O  D O M I N I.
    Item {
        anchors.fill: parent
        // They come after the controls, so the eye lands on those first.
        opacity: 0
        SequentialAnimation on opacity {
            PauseAnimation { duration: Theme.fade }
            NumberAnimation { to: 1; duration: Theme.drift }
        }

        Repeater {
            // [letter, x, y, size, colour, mirrored, opacity]
            model: [
                ["A", 0.115, 0.17, 150, "star", false, 1.0],
                ["N", 0.165, 0.42, 92, "ghost", false, 0.85],
                ["N", 0.04, 0.66, 104, "ink", false, 1.0],
                ["O", 0.19, 0.74, 84, "ink", false, 0.95],
                ["D", 0.42, 0.05, 76, "star", false, 0.9],
                ["O", 0.655, 0.03, 96, "star", false, 1.0],
                ["M", 0.875, 0.20, 120, "ghost", false, 0.9],
                ["I", 0.845, 0.41, 110, "blue", false, 1.0],
                ["N", 0.935, 0.60, 170, "ink", true, 1.0],
                ["I", 0.785, 0.74, 84, "ink", false, 0.95]
            ]
            delegate: Text {
                required property var modelData
                x: backdrop.width * modelData[1]
                y: backdrop.height * modelData[2]
                text: modelData[0]
                font.family: Theme.serif
                font.pixelSize: modelData[3]
                color: ({ ink: backdrop.ink, blue: backdrop.blue, ghost: backdrop.ghost, star: Theme.sky.star })[modelData[4]]
                opacity: modelData[6]
                transform: Scale {
                    origin.x: 40
                    xScale: modelData[5] ? -1 : 1
                }
            }
        }
    }
}
