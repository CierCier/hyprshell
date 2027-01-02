import QtQuick
import QtQuick.Shapes
import qs.theme

// One annotation, in picture pixels. `mark` is { tool, color, size, pts: [[x, y], …], text, n }.
Item {
    id: root
    required property var mark
    property Item picture       // what the mosaic covers
    readonly property var a: mark.pts[0]
    readonly property var b: mark.pts[mark.pts.length - 1]
    readonly property real s: mark.size
    readonly property rect box: Qt.rect(Math.min(a[0], b[0]), Math.min(a[1], b[1]), Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1]))
    readonly property bool stroke: ["pen", "highlight", "line", "arrow", "box", "ellipse"].includes(mark.tool)

    // A line through the middles of a freehand stroke, so it bends instead of cornering.
    function path(): string {
        const p = mark.pts, xy = v => `${v[0].toFixed(1)} ${v[1].toFixed(1)}`;
        switch (mark.tool) {
        case "box":
            const r = Math.min(s * 1.6, box.width / 2, box.height / 2), w = box.width - 2 * r, h = box.height - 2 * r;
            return `M${box.x + r} ${box.y}h${w}a${r} ${r} 0 0 1 ${r} ${r}v${h}a${r} ${r} 0 0 1 ${-r} ${r}h${-w}a${r} ${r} 0 0 1 ${-r} ${-r}v${-h}a${r} ${r} 0 0 1 ${r} ${-r}z`;
        case "ellipse":
            return `M${box.x} ${box.y + box.height / 2}a${box.width / 2} ${box.height / 2} 0 1 0 ${box.width} 0a${box.width / 2} ${box.height / 2} 0 1 0 ${-box.width} 0`;
        case "line":
            return `M${xy(a)}L${xy(b)}`;
        case "arrow": {
            const t = Math.atan2(b[1] - a[1], b[0] - a[0]), l = Math.min(s * 5.5, Math.hypot(b[0] - a[0], b[1] - a[1]) * 0.6);
            const wing = o => [b[0] - Math.cos(t + o) * l, b[1] - Math.sin(t + o) * l];
            return `M${xy(a)}L${xy(b)}M${xy(wing(0.5))}L${xy(b)}L${xy(wing(-0.5))}`;
        }
        default: {
            if (p.length < 3)
                return `M${xy(a)}L${xy([b[0] + 0.1, b[1]])}`;
            let d = `M${xy(p[0])}`;
            for (let i = 1; i < p.length - 1; i++)
                d += `Q${xy(p[i])} ${xy([(p[i][0] + p[i + 1][0]) / 2, (p[i][1] + p[i + 1][1]) / 2])}`;
            return d + `L${xy(b)}`;
        }
        }
    }
    // Whether a click at x, y means this mark.
    function holds(x: real, y: real): bool {
        const near = s * 2 + 10;
        if (mark.tool === "text")
            return x > words.x - near && y > words.y - near && x < words.x + words.width + near && y < words.y + words.height + near;
        if (mark.tool === "number")
            return Math.hypot(x - a[0], y - a[1]) < disc.width / 2 + 4;
        if (["pen", "highlight"].includes(mark.tool))
            return mark.pts.some(p => Math.hypot(p[0] - x, p[1] - y) < near);
        return x > box.x - near && y > box.y - near && x < box.x + box.width + near && y < box.y + box.height + near;
    }

    Shape {
        visible: root.stroke
        opacity: root.mark.tool === "highlight" ? 0.38 : 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.stroke ? root.mark.color : "transparent"
            strokeWidth: root.mark.tool === "highlight" ? root.s * 5 : root.s
            fillColor: "transparent"
            capStyle: root.mark.tool === "highlight" ? ShapePath.FlatCap : ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.stroke ? root.path() : "" }
        }
    }
    // Blocks too coarse to read back. Each takes one sample, so the detail is gone, not hidden.
    ShaderEffectSource {
        readonly property real cell: Math.max(14, root.s * 4)
        visible: root.mark.tool === "mosaic"
        x: root.box.x
        y: root.box.y
        width: root.box.width
        height: root.box.height
        sourceItem: visible ? root.picture : null
        sourceRect: root.box
        textureSize: Qt.size(Math.max(1, Math.round(width / cell)), Math.max(1, Math.round(height / cell)))
        smooth: false
    }
    Text {
        id: words
        visible: root.mark.tool === "text"
        x: root.a[0]
        y: root.a[1]
        color: root.mark.color
        font.family: Theme.sans
        font.weight: Font.DemiBold
        font.pixelSize: root.s * 6
        textFormat: Text.PlainText
        text: root.mark.text ?? ""
    }
    Rectangle {
        id: disc
        visible: root.mark.tool === "number"
        x: root.a[0] - width / 2
        y: root.a[1] - height / 2
        width: root.s * 9
        height: width
        radius: width / 2
        color: root.mark.color
        Text {
            anchors.centerIn: parent
            color: root.mark.color.hslLightness > 0.7 ? Theme.pens[4] : Theme.pens[5]
            font.family: Theme.serif
            font.weight: Font.DemiBold
            font.pixelSize: parent.width * 0.58
            text: root.mark.n ?? ""
        }
    }
}
