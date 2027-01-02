import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// Drag an area, click a window, or press Enter for the whole screen. Then mark it up where it lies,
// set it on a backdrop, and copy or save it. Everything inside `sheet` is in picture pixels.
Item {
    id: root
    readonly property real ratio: Shot.loose ? 1 : base.implicitWidth / Math.max(1, width)     // picture pixels per screen unit
    readonly property real density: QsWindow.window?.devicePixelRatio ?? 1
    property rect crop: Qt.rect(0, 0, 0, 0)
    readonly property bool chosen: crop.width > 0
    property bool dragging: false
    readonly property bool pointed: hand.containsMouse
    readonly property bool staged: Shot.loose || framed     // shown in the middle instead of in place

    property list<var> marks: []
    property list<var> undone: []
    property list<var> before: []       // earlier versions of marks
    property var draft: null
    property int held: -1               // the mark being moved
    property string tool: "move"
    property color ink: inks[0]
    property real weight: 3
    readonly property list<color> inks: ["#6f86d6", "#c4606f", "#d9a35e", "#5f9c86", "#2b3450", "#f2f4f9"]

    // The backdrop.
    property bool framed: false
    property real pad: 0.07
    property real corner: 0.35
    property real lift: 0.6
    property string scene: "sky"
    readonly property real border: framed ? Math.round(Math.max(crop.width, crop.height) * pad) : 0

    function put(list: var) {
        before = [...before, marks];
        undone = [];
        marks = list;
    }
    function undo() {
        if (!before.length)
            return;
        undone = [...undone, marks];
        marks = before[before.length - 1];
        before = before.slice(0, -1);
    }
    function redo() {
        if (!undone.length)
            return;
        before = [...before, marks];
        marks = undone[undone.length - 1];
        undone = undone.slice(0, -1);
    }

    // The open panel, then the windows you can see, front first, in picture pixels.
    readonly property list<rect> windows: {
        if (Ui.panelScreen === Shot.screen && Ui.panel !== "") {
            const at = Ui.card?.mapToItem(null, 0, 0);
            if (!at)
                return [];      // it fills the screen
            return [root.clip(Qt.rect(at.x * ratio, at.y * ratio, Ui.card.width * ratio, Ui.card.height * ratio)), ...below];
        }
        return below;
    }
    readonly property list<rect> below: {
        const m = Hyprland.monitorFor(Shot.screen);
        const all = (m?.activeWorkspace?.toplevels.values ?? []).map(t => t.lastIpcObject).filter(o => o?.at);
        all.sort((a, b) => (b.fullscreen - a.fullscreen) || (b.floating - a.floating) || a.focusHistoryID - b.focusHistoryID);
        return all.map(o => root.clip(Qt.rect((o.at[0] - m.x) * ratio, (o.at[1] - m.y) * ratio, o.size[0] * ratio, o.size[1] * ratio)));
    }
    function clip(r: rect): rect {
        const x = Math.max(0, Math.round(r.x)), y = Math.max(0, Math.round(r.y));
        return Qt.rect(x, y, Math.max(0, Math.min(base.implicitWidth, Math.round(r.x + r.width)) - x), Math.max(0, Math.min(base.implicitHeight, Math.round(r.y + r.height)) - y));
    }
    readonly property rect everything: Qt.rect(0, 0, base.implicitWidth, base.implicitHeight)
    readonly property rect under: {
        const x = hand.mouseX * ratio, y = hand.mouseY * ratio;
        return windows.find(w => x >= w.x && y >= w.y && x < w.x + w.width && y < w.y + w.height) ?? everything;
    }
    function settle(r: rect) {
        crop = r;
        if (Shot.mode === "copy")
            finish(true, false);
        else if (Shot.mode === "text")
            finish(false, false, true);
    }

    property bool busy: false
    function finish(copy: bool, save: bool, read = false) {
        if (busy || !chosen)
            return;
        typed.commit();
        busy = true;
        const path = `${Shot.temp}-out-${Date.now()}.png`;
        // One picture pixel per pixel, whatever the screen's scale. Qt multiplies the size it is asked for by that
        // scale, so some sizes cannot be had: those take one more row or column of the screen.
        const whole = n => Math.round(Math.round(n / density) * density) === n;
        const grown = (at, n, most) => whole(n + border * 2) ? [at, n] : at + n < most ? [at, n + 1] : at > 0 ? [at - 1, n + 1] : [at, n - 1];
        for (let i = 0; i < 4 && !(whole(sheet.width) && whole(sheet.height)); i++) {
            const [x, w] = grown(crop.x, crop.width, base.implicitWidth), [y, h] = grown(crop.y, crop.height, base.implicitHeight);
            crop = Qt.rect(x, y, w, h);
        }
        const ok = sheet.grabToImage(shot => {
            if (!shot.saveToFile(path))
                Ui.run(["notify-send", "-e", "-a", "Capture", "Could not write the picture"]);
            else if (read)
                Shot.read(path);
            else
                Shot.deliver(path, copy, save);
            Shot.close();
        }, Qt.size(Math.round(sheet.width / density), Math.round(sheet.height / density)));
        if (!ok)
            busy = false;
    }
    function film() {
        Shot.record(crop.x / ratio + Shot.screen.x, crop.y / ratio + Shot.screen.y, crop.width / ratio, crop.height / ratio);
        Shot.close();
    }

    readonly property var keys: ({ [Qt.Key_V]: "move", [Qt.Key_P]: "pen", [Qt.Key_H]: "highlight", [Qt.Key_A]: "arrow", [Qt.Key_L]: "line", [Qt.Key_R]: "box", [Qt.Key_O]: "ellipse", [Qt.Key_T]: "text", [Qt.Key_N]: "number", [Qt.Key_B]: "mosaic" })
    property string frozen: ""      // the picture this opened with, thrown away afterwards
    Component.onCompleted: frozen = Shot.file
    Component.onDestruction: Shot.discard(frozen)

    focus: true
    Keys.onPressed: e => {
        const ctrl = e.modifiers & Qt.ControlModifier;
        e.accepted = true;
        if (e.key === Qt.Key_Escape && chosen && !Shot.loose && !framed && !marks.length)
            crop = Qt.rect(0, 0, 0, 0);
        else if (e.key === Qt.Key_Escape)
            Shot.close();
        else if (!chosen)
            e.accepted = false;
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
            finish(true, true);
        else if (ctrl && e.key === Qt.Key_C)
            finish(true, false);
        else if (ctrl && e.key === Qt.Key_S)
            finish(false, true);
        else if (ctrl && e.key === Qt.Key_Z)
            e.modifiers & Qt.ShiftModifier ? redo() : undo();
        else if (ctrl && e.key === Qt.Key_Y)
            redo();
        else if (!ctrl && e.key === Qt.Key_F)
            framed = !framed;
        else if (!ctrl && keys[e.key])
            tool = keys[e.key];
        else
            e.accepted = false;
    }

    // The frozen screen.
    Image {
        id: base
        anchors.fill: Shot.loose ? undefined : parent
        visible: !Shot.loose
        source: Shot.file ? `file://${Shot.file}` : ""
        cache: false
        onStatusChanged: {
            if (status === Image.Ready && Shot.loose)
                root.crop = root.everything;
            else if (status === Image.Error)
                Shot.close();
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.main.night || !root.staged ? Qt.rgba(0.09, 0.12, 0.2, 1) : Theme.main.wash
        opacity: root.staged ? 0.9 : root.chosen || root.dragging ? 0.5 : 0.22
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on color { ColorAnimation { duration: 220 } }
    }

    // What a click would take.
    Item {
        id: hint
        visible: !root.chosen && !root.dragging && hand.containsMouse
        x: root.under.x / root.ratio
        y: root.under.y / root.ratio
        width: root.under.width / root.ratio
        height: root.under.height / root.ratio
        // Windows are far apart, so it fades in on each rather than stretch between them.
        NumberAnimation on opacity { id: dawn; from: 0; to: 1; duration: 260 }
        Connections {
            target: root
            function onUnderChanged() { dawn.restart(); }
        }
        clip: true
        Image {
            x: -hint.x
            y: -hint.y
            width: root.width
            height: root.height
            source: base.source
            cache: false
        }
    }

    // The picture, its marks and its backdrop: exactly what gets saved.
    Item {
        id: sheet
        readonly property real fit: Math.min(1, (root.width - 120) / width, (root.height - 190) / height)
        readonly property real zoom: root.staged ? Math.min(fit, 1 / root.density) : 1 / root.ratio
        visible: root.chosen || root.dragging
        width: Math.max(1, root.crop.width + root.border * 2)
        height: Math.max(1, root.crop.height + root.border * 2)
        transformOrigin: Item.TopLeft
        scale: zoom
        x: root.staged ? (root.width - width * zoom) / 2 : root.crop.x / root.ratio
        y: root.staged ? (root.height - 70 - height * zoom) / 2 : root.crop.y / root.ratio
        Behavior on x { enabled: glide.running; Glide { duration: 440 } }
        Behavior on y { enabled: glide.running; Glide { duration: 440 } }
        Behavior on scale { enabled: glide.running; Glide { duration: 440 } }

        Item {
            anchors.fill: parent
            visible: root.framed
            clip: true
            Rectangle {
                anchors.fill: parent
                visible: root.scene !== "clear"
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0; color: ({ sky: "#5f6b8c", dusk: "#39425f", dawn: "#cdd6ec", paper: "#eceff6" })[root.scene] ?? "transparent" }
                    GradientStop { position: 1; color: ({ sky: "#dbe1ee", dusk: "#9aa7cb", dawn: "#f0dde0", paper: "#dfe4ee" })[root.scene] ?? "transparent" }
                }
            }
            Image {
                anchors.fill: parent
                visible: root.scene === "sky"
                opacity: 0.4     // over the gradient, so it never reaches black or white
                source: visible ? "../art/sky-blur.jpg" : ""
                fillMode: Image.PreserveAspectCrop
            }
        }
        RectangularShadow {
            anchors.fill: frame
            visible: root.framed && root.lift > 0 && root.scene !== "clear"
            radius: frame.round
            blur: root.border * 0.9
            offset.y: root.border * 0.22
            color: Qt.rgba(0.05, 0.08, 0.2, root.lift * 0.6)
        }
        Item {
            id: frame
            readonly property real round: root.framed ? Math.round(root.corner * Math.min(width, height) * 0.12) : 0
            x: root.border
            y: root.border
            width: Math.max(1, root.crop.width)
            height: Math.max(1, root.crop.height)
            clip: true
            layer.enabled: round > 0
            layer.textureSize: Qt.size(width, height)
            layer.effect: ShaderEffect {
                readonly property real radius: frame.round
                readonly property vector2d size: Qt.vector2d(frame.width, frame.height)
                fragmentShader: "../shaders/round.frag.qsb"
            }

            Item {
                id: page
                x: -root.crop.x
                y: -root.crop.y
                width: base.implicitWidth
                height: base.implicitHeight
                Image {
                    id: photo
                    width: base.implicitWidth
                    height: base.implicitHeight
                    source: base.source
                    cache: false
                }
                Repeater {
                    id: drawn
                    model: root.marks
                    Mark {
                        required property var modelData
                        required property int index
                        mark: modelData
                        picture: photo
                    }
                }
                Loader {
                    active: root.draft !== null
                    sourceComponent: Mark {
                        mark: root.draft
                        picture: photo
                    }
                }
                TextInput {
                    id: typed
                    property bool open: false
                    visible: open
                    color: root.ink
                    font.family: Theme.sans
                    font.weight: Font.DemiBold
                    font.pixelSize: root.weight * root.scaleOf() * 6
                    cursorDelegate: Rectangle {
                        visible: typed.open
                        width: 2 / sheet.zoom
                        color: root.ink
                    }
                    function begin(px: real, py: real) {
                        commit();
                        x = px;
                        y = py - font.pixelSize * 0.65;
                        text = "";
                        open = true;
                        forceActiveFocus();
                    }
                    function commit() {
                        if (!open)
                            return;
                        open = false;
                        if (text.trim())
                            root.put([...root.marks, { tool: "text", color: root.ink, size: root.weight * root.scaleOf(), pts: [[x, y]], text }]);
                        root.forceActiveFocus();
                    }
                    Keys.onReturnPressed: commit()      // or Enter would go on to finish the picture
                    Keys.onEnterPressed: commit()
                    Keys.onEscapePressed: {
                        open = false;
                        root.forceActiveFocus();
                    }
                }
            }
        }
    }
    Timer { id: glide; interval: 480 }
    onFramedChanged: glide.restart()

    // A stroke looks the same width on screen however large the picture is.
    function scaleOf(): real {
        return Math.max(1, 1 / sheet.zoom);
    }

    // The edge of the selection. Not part of the picture.
    Rectangle {
        visible: (root.chosen || root.dragging) && !root.staged
        x: sheet.x - 1
        y: sheet.y - 1
        width: sheet.width * sheet.scale + 2
        height: sheet.height * sheet.scale + 2
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(0.88, 0.91, 0.98, 0.75)
        Repeater {
            model: root.chosen && root.tool === "move" ? [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]] : []
            Lens {
                required property var modelData
                x: modelData[0] * parent.width - 7
                y: modelData[1] * parent.height - 7
                width: 14
                height: 14
                radius: 7
                active: true
                depth: 0.5
            }
        }
    }

    MouseArea {
        id: hand
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: !root.chosen ? Qt.CrossCursor : root.tool === "text" ? Qt.IBeamCursor : root.tool === "move" ? shape : Qt.CrossCursor
        property int shape: Qt.ArrowCursor
        property point from
        property rect was
        property var grip: null      // which edges follow the pointer: [-1|0|1, -1|0|1], or [0, 0] for the whole

        function spot(e: var): point {
            return root.chosen ? Qt.point((e.x - sheet.x) / sheet.zoom - root.border + root.crop.x, (e.y - sheet.y) / sheet.zoom - root.border + root.crop.y) : Qt.point(e.x * root.ratio, e.y * root.ratio);
        }
        function edges(e: var): var {
            if (root.staged)
                return null;
            const l = sheet.x, t = sheet.y, r = l + sheet.width * sheet.zoom, b = t + sheet.height * sheet.zoom, n = 9;
            if (e.x < l - n || e.y < t - n || e.x > r + n || e.y > b + n)
                return null;
            return [Math.abs(e.x - l) < n ? -1 : Math.abs(e.x - r) < n ? 1 : 0, Math.abs(e.y - t) < n ? -1 : Math.abs(e.y - b) < n ? 1 : 0];
        }

        onPressed: e => {
            if (e.button === Qt.RightButton) {
                if (root.chosen && !Shot.loose && !root.marks.length)
                    root.crop = Qt.rect(0, 0, 0, 0);
                else if (!root.chosen)
                    Shot.close();
                return;
            }
            typed.commit();
            root.forceActiveFocus();
            const p = spot(e);
            from = p;
            was = root.crop;
            if (!root.chosen) {
                root.dragging = false;
            } else if (root.tool === "move") {
                root.held = -1;
                for (let i = drawn.count - 1; i >= 0 && root.held < 0; i--)
                    if (drawn.itemAt(i).holds(p.x, p.y))
                        root.held = i;
                grip = root.held < 0 ? edges(e) : null;
                if (root.held < 0 && !grip && !root.staged) {
                    root.crop = Qt.rect(0, 0, 0, 0);    // start over from here
                    from = Qt.point(e.x * root.ratio, e.y * root.ratio);
                }
                lastMarks = root.marks;
            } else if (root.tool === "text") {
                typed.begin(p.x, p.y);
            } else if (root.tool === "number") {
                root.put([...root.marks, { tool: "number", color: root.ink, size: root.weight * root.scaleOf(), pts: [[p.x, p.y]], n: root.marks.filter(m => m.tool === "number").length + 1 }]);
            } else {
                root.draft = { tool: root.tool, color: root.ink, size: root.weight * root.scaleOf(), pts: [[p.x, p.y], [p.x, p.y]] };
            }
        }
        property var lastMarks: []
        onPositionChanged: e => {
            loupe.look(e.x, e.y);
            if (!pressed) {
                const g = root.chosen && root.tool === "move" ? edges(e) : null;
                shape = !g ? Qt.ArrowCursor : !g[0] && !g[1] ? Qt.SizeAllCursor : !g[0] ? Qt.SizeVerCursor : !g[1] ? Qt.SizeHorCursor : g[0] === g[1] ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor;
                return;
            }
            if (!(pressedButtons & Qt.LeftButton))
                return;
            if (!root.chosen || root.dragging) {
                const p = Qt.point(e.x * root.ratio, e.y * root.ratio);
                if (root.dragging || Math.hypot(p.x - from.x, p.y - from.y) > 5 * root.ratio) {
                    root.dragging = true;
                    root.crop = root.clip(Qt.rect(Math.min(p.x, from.x), Math.min(p.y, from.y), Math.max(1, Math.abs(p.x - from.x)), Math.max(1, Math.abs(p.y - from.y))));
                }
                return;
            }
            const p = spot(e);
            if (root.draft) {
                const d = root.draft;
                const end = e.modifiers & Qt.ShiftModifier && !["pen", "highlight"].includes(d.tool) ? straight(d.pts[0], p, d.tool) : [p.x, p.y];
                root.draft = Object.assign({}, d, { pts: ["pen", "highlight"].includes(d.tool) ? [...d.pts, end] : [d.pts[0], end] });
            } else if (root.held >= 0) {
                const dx = p.x - from.x, dy = p.y - from.y;
                root.marks = lastMarks.map((m, i) => i === root.held ? Object.assign({}, m, { pts: m.pts.map(q => [q[0] + dx, q[1] + dy]) }) : m);
            } else if (grip) {
                // Measured on the screen, because the picture moves with the selection.
                const q = Qt.point(e.x * root.ratio, e.y * root.ratio), dx = q.x - from.x, dy = q.y - from.y;
                if (!grip[0] && !grip[1]) {
                    root.crop = Qt.rect(Math.max(0, Math.min(base.implicitWidth - was.width, Math.round(was.x + dx))), Math.max(0, Math.min(base.implicitHeight - was.height, Math.round(was.y + dy))), was.width, was.height);
                } else {
                    const l = was.x + (grip[0] < 0 ? dx : 0), r = was.x + was.width + (grip[0] > 0 ? dx : 0), t = was.y + (grip[1] < 0 ? dy : 0), b = was.y + was.height + (grip[1] > 0 ? dy : 0);
                    root.crop = root.clip(Qt.rect(Math.min(l, r), Math.min(t, b), Math.max(8, Math.abs(r - l)), Math.max(8, Math.abs(b - t))));
                }
            }
        }
        // Shift: squares, circles, and lines at 45° steps.
        function straight(a: var, p: point, tool: string): var {
            const dx = p.x - a[0], dy = p.y - a[1];
            if (["line", "arrow"].includes(tool)) {
                const t = Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) * Math.PI / 4, l = Math.hypot(dx, dy);
                return [a[0] + Math.cos(t) * l, a[1] + Math.sin(t) * l];
            }
            const l = Math.max(Math.abs(dx), Math.abs(dy));
            return [a[0] + Math.sign(dx) * l, a[1] + Math.sign(dy) * l];
        }
        onReleased: e => {
            if (e.button !== Qt.LeftButton)
                return;
            if (root.dragging) {
                root.dragging = false;
                root.settle(root.crop);
            } else if (!root.chosen) {
                root.settle(root.under);
            } else if (root.draft) {
                const d = root.draft, a = d.pts[0], b = d.pts[d.pts.length - 1];
                root.draft = null;
                if (d.pts.length > 3 || Math.hypot(a[0] - b[0], a[1] - b[1]) > 4)
                    root.put([...root.marks, d]);
            } else if (root.held >= 0 && root.marks !== lastMarks) {
                const now = root.marks;
                root.marks = lastMarks;
                root.put(now);
            }
        }
        onDoubleClicked: if (root.chosen && root.tool === "move" && root.held < 0) root.finish(true, true)
        onWheel: w => root.weight = Math.max(1, Math.min(12, root.weight + Math.sign(w.angleDelta.y) * 0.5))
    }

    // Before the selection: a close look at the pixel under the pointer, and its colour.
    function takeColor() {
        Quickshell.clipboardText = loupe.hex;
        Ui.run(["notify-send", "-a", "Capture", "Colour copied", loupe.hex]);
        Shot.close();
    }
    Item {
        id: loupe
        property string hex: ""
        property point at
        function look(x: real, y: real) {
            at = Qt.point(Math.floor(x * root.ratio), Math.floor(y * root.ratio));
            eye.requestPaint();
        }
        visible: !root.chosen && !Shot.loose && hand.containsMouse && Shot.mode !== "text" || root.dragging
        x: hand.mouseX + (hand.mouseX > root.width - 190 ? -width - 26 : 26)
        y: hand.mouseY + (hand.mouseY > root.height - 190 ? -height - 26 : 26)
        width: 124
        height: 152

        ClippingRectangle {
            width: 124
            height: 124
            radius: 62
            color: Theme.main.wash
            Canvas {
                id: eye
                anchors.fill: parent
                property string from: base.source
                onFromChanged: if (from) loadImage(from)
                onImageLoaded: requestPaint()
                onPaint: {
                    const g = getContext("2d");
                    g.reset();
                    if (!isImageLoaded(from) || loupe.at.x < 0 || loupe.at.y < 0 || loupe.at.x >= base.implicitWidth || loupe.at.y >= base.implicitHeight)
                        return;
                    g.imageSmoothingEnabled = false;
                    const n = 15, cell = width / n;
                    g.drawImage(from, loupe.at.x, loupe.at.y, 1, 1, 0, 0, 2, 2);
                    const d = g.getImageData(0, 0, 1, 1).data;
                    loupe.hex = "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("");
                    g.reset();
                    g.imageSmoothingEnabled = false;
                    // Only what is on the screen: reading past its edge is an error.
                    const l = Math.max(0, loupe.at.x - 7), t = Math.max(0, loupe.at.y - 7);
                    const w = Math.min(base.implicitWidth, loupe.at.x + 8) - l, h = Math.min(base.implicitHeight, loupe.at.y + 8) - t;
                    if (w > 0 && h > 0)
                        g.drawImage(from, l, t, w, h, (l - loupe.at.x + 7) * cell, (t - loupe.at.y + 7) * cell, w * cell, h * cell);
                    g.strokeStyle = "rgba(240, 243, 250, 0.9)";
                    g.strokeRect(7 * cell, 7 * cell, cell, cell);
                }
            }
        }
        Lens {
            width: 124
            height: 124
            radius: 62
        }
        Glass {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 130
            width: tag.implicitWidth + 22
            height: 24
            radius: 12
            contours: false
            shadow: false
            Txt {
                id: tag
                anchors.centerIn: parent
                font.pixelSize: 12
                text: root.dragging ? `${Math.round(root.crop.width)} × ${Math.round(root.crop.height)}` : loupe.hex
            }
        }
    }

    // The tools.
    Panel {
        id: bar
        readonly property real below: sheet.y + sheet.height * sheet.zoom + 14
        visible: opacity > 0
        opacity: root.chosen && !root.dragging && !root.busy && (Shot.mode === "area" || Shot.loose) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        width: tools.width + 20
        height: 46
        radius: 23
        contours: false
        x: root.staged ? (root.width - width) / 2 : Math.max(12, Math.min(root.width - width - 12, sheet.x + sheet.width * sheet.zoom / 2 - width / 2))
        y: root.staged ? root.height - 74 : below + height < root.height - 10 ? below : sheet.y - height - 14 > 10 ? sheet.y - height - 14 : sheet.y + sheet.height * sheet.zoom - height - 14

        Track {
            id: lens
            radius: 15
            active: target === null || target === resting
        }
        Row {
            id: tools
            x: 10
            y: 8
            spacing: 2
            Repeater {
                model: [["move", "mouse-pointer-2"], ["pen", "pen-line"], ["highlight", "highlighter"], ["arrow", "move-up-right"], ["line", "minus"], ["box", "square"], ["ellipse", "circle"], ["text", "type"], ["number", "list-ordered"], ["mosaic", "grid-3x3"]]
                IconBtn {
                    id: kind
                    required property var modelData
                    readonly property bool mine: root.tool === modelData[0]
                    bare: true
                    icon: modelData[1]
                    tint: mine ? Theme.main.blue : Theme.main.ink
                    onMineChanged: if (mine) lens.resting = kind
                    Component.onCompleted: if (mine) lens.resting = kind
                    onHoveredChanged: lens.look(this, hovered)
                    onClicked: {
                        typed.commit();
                        root.tool = modelData[0];
                    }
                }
            }
            Item { width: 10; height: 30 }
            Repeater {
                model: root.inks
                Item {
                    id: pot
                    required property color modelData
                    readonly property bool mine: Qt.colorEqual(root.ink, modelData)
                    width: 24
                    height: 30
                    Rectangle {
                        anchors.centerIn: parent
                        width: pot.mine ? 18 : 13
                        height: width
                        radius: width / 2
                        color: pot.modelData
                        border.width: 1
                        border.color: Theme.main.line
                        Behavior on width { Glide { duration: 240 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.ink = pot.modelData
                    }
                }
            }
            // How thick. Scrolling does the same.
            Item {
                width: 30
                height: 30
                Rectangle {
                    anchors.centerIn: parent
                    width: 3 + root.weight * 1.4
                    height: width
                    radius: width / 2
                    color: Theme.main.sub
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.weight = root.weight < 2.5 ? 3 : root.weight < 5 ? 6 : root.weight < 8 ? 10 : 2
                }
            }
            IconBtn { bare: true; icon: "undo-2"; opacity: root.before.length ? 1 : 0.35; onHoveredChanged: lens.look(this, hovered); onClicked: root.undo() }
            IconBtn { bare: true; icon: "redo-2"; opacity: root.undone.length ? 1 : 0.35; onHoveredChanged: lens.look(this, hovered); onClicked: root.redo() }
            Item { width: 10; height: 30 }
            IconBtn { bare: true; icon: "sparkles"; tint: root.framed ? Theme.main.blue : Theme.main.ink; onHoveredChanged: lens.look(this, hovered); onClicked: root.framed = !root.framed }
            IconBtn { bare: true; icon: "scan-text"; onHoveredChanged: lens.look(this, hovered); onClicked: root.finish(false, false, true) }
            IconBtn {
                // Right click: with the sound of the computer, or without.
                visible: !Shot.loose
                bare: true
                icon: "video"
                tint: Prefs.recordSound ? Theme.main.blue : Theme.main.ink
                onHoveredChanged: lens.look(this, hovered)
                onClicked: root.film()
                onRightClicked: Prefs.recordSound = !Prefs.recordSound
            }
            Item { width: 10; height: 30 }
            IconBtn { bare: true; icon: "download"; onHoveredChanged: lens.look(this, hovered); onClicked: root.finish(false, true) }
            IconBtn { bare: true; icon: "copy"; onHoveredChanged: lens.look(this, hovered); onClicked: root.finish(true, false) }
            IconBtn { icon: "check"; on: true; onClicked: root.finish(true, true) }
        }
    }

    // The backdrop's own settings.
    Panel {
        visible: opacity > 0
        opacity: root.framed && bar.opacity === 1 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        width: 236
        height: knobs.height + 40
        contours: false
        Column {
            id: knobs
            x: 20
            y: 20
            width: parent.width - 40
            spacing: 14
            Row {
                spacing: 8
                Repeater {
                    model: [["sky", "#7d86a8", "#eef1f7"], ["dusk", "#39425f", "#9aa7cb"], ["dawn", "#cdd6ec", "#f0dde0"], ["paper", "#eceff6", "#dfe4ee"], ["clear", "transparent", "transparent"]]
                    Item {
                        id: view
                        required property var modelData
                        width: 32
                        height: 32
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: 13
                            gradient: Gradient {
                                GradientStop { position: 0; color: view.modelData[1] }
                                GradientStop { position: 1; color: view.modelData[2] }
                            }
                        }
                        Lens {
                            anchors.fill: parent
                            radius: 16
                            active: root.scene === view.modelData[0]
                            depth: 0.3
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.scene = view.modelData[0]
                        }
                    }
                }
            }
            Repeater {
                model: [["Space", "pad", 0.2], ["Corners", "corner", 1], ["Shadow", "lift", 1]]
                Column {
                    id: knob
                    required property var modelData
                    width: knobs.width
                    spacing: 8
                    Txt { font.pixelSize: 12; color: Theme.main.sub; text: knob.modelData[0] }
                    Ruler {
                        width: parent.width
                        value: root[knob.modelData[1]] / knob.modelData[2]
                        onMoved: v => root[knob.modelData[1]] = v * knob.modelData[2]
                    }
                }
            }
        }
    }
}
