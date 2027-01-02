import QtQuick
import qs.theme

// The moon at a point in its cycle: 0 new, 0.5 full.
Canvas {
    id: root
    property real phase: 0.5
    property color lit: Theme.sky.moonLit
    property color dark: Theme.sky.moonDark
    property color rim: Theme.sky.moonDark
    property color sea: Theme.sky.moonSea

    onPhaseChanged: requestPaint()
    onLitChanged: requestPaint()
    onDarkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const g = getContext("2d");
        g.reset();
        const r = width / 2 - 1;
        g.translate(width / 2, height / 2);
        g.beginPath();
        g.arc(0, 0, r, 0, Math.PI * 2);
        g.fillStyle = dark;
        g.fill();
        // Lit limb on the right while waxing, left while waning; the terminator is half an ellipse.
        g.save();
        if (phase > 0.5)
            g.scale(-1, 1);
        const k = Math.cos((phase > 0.5 ? 1 - phase : phase) * 2 * Math.PI);
        g.beginPath();
        for (let i = 0; i <= 40; i++) {
            const a = -Math.PI / 2 + i / 40 * Math.PI;
            g.lineTo(Math.cos(a) * r, Math.sin(a) * r);
        }
        for (let i = 40; i >= 0; i--) {
            const a = -Math.PI / 2 + i / 40 * Math.PI;
            g.lineTo(Math.cos(a) * r * k, Math.sin(a) * r);
        }
        g.closePath();
        g.fillStyle = lit;
        g.fill();
        // The seas, on the lit part only, so a full moon is not an empty circle. They stay put as it wanes.
        g.clip();
        if (phase > 0.5)
            g.scale(-1, 1);
        g.fillStyle = sea;
        for (const [x, y, size, strength] of [[-0.34, -0.36, 0.36, 0.75], [0.3, -0.34, 0.25, 0.6], [0.5, -0.02, 0.2, 0.5], [-0.52, 0.14, 0.27, 0.55], [-0.12, 0.42, 0.2, 0.45], [0.22, 0.68, 0.09, 0.6]]) {
            g.globalAlpha = strength;
            g.beginPath();
            g.arc(x * r, y * r, size * r, 0, Math.PI * 2);
            g.fill();
        }
        g.restore();
        g.beginPath();
        g.arc(0, 0, r, 0, Math.PI * 2);
        g.strokeStyle = rim;
        g.lineWidth = 1;
        g.stroke();
    }
}
