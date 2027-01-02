import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// The bar's constellation, opened out: every workspace with its windows, live. Click to go, drag to move,
// middle click to close, type to find. The previews exist only while this is open.
Item {
    id: root
    readonly property var here: Hyprland.monitorFor(Ui.panelScreen)
    readonly property int current: here?.activeWorkspace?.id ?? 1
    property string query: ""
    property int chosen: current            // workspace
    property var moving: null               // the window being dragged
    property int target: -1                 // the workspace it is over

    // Those in use, the one you are on, and one empty to move into.
    readonly property list<int> ids: {
        const used = Hyprland.workspaces.values.filter(w => w.id > 0 && w.toplevels.values.length > 0).map(w => w.id);
        const all = new Set([...used, current]);
        for (let i = 1; i <= 10; i++)
            if (!all.has(i)) {
                all.add(i);
                break;
            }
        return [...all].sort((a, b) => a - b);
    }
    readonly property int across: ids.length <= 3 ? ids.length : ids.length <= 4 ? 2 : ids.length <= 6 ? 3 : ids.length <= 8 ? 4 : 5
    readonly property int rows: Math.ceil(ids.length / across)
    readonly property real gap: 44
    readonly property real cardWidth: Math.min((width - 160 - gap * (across - 1)) / across, (height - 190 - (gap + 26) * (rows - 1)) / rows * width / height, 620)
    readonly property real cardHeight: cardWidth * height / width
    readonly property list<real> drift: [6, -8, 3, -10, 8, -5, 7, -8, 5, -6]

    function spot(i: int): point {
        const row = Math.floor(i / across), n = row < rows - 1 ? across : ids.length - across * row;
        return Qt.point(width / 2 + ((i % across) - (n - 1) / 2) * (cardWidth + gap),
            height / 2 - 6 + (row - (rows - 1) / 2) * (cardHeight + gap + 26) + drift[i % 10] * (rows > 1 ? 0.6 : 1));
    }
    function go(id: int) {
        Ui.focusWorkspace(String(id));
    }
    function visit(w: HyprlandToplevel) {
        Ui.focusWindow(w.address);
    }
    function send(w: HyprlandToplevel, id: int) {
        Ui.dispatch(`hl.dsp.window.move({ workspace = "${id}", window = "address:0x${w.address}", follow = false })`, `movetoworkspacesilent ${id},address:0x${w.address}`);
        again.restart();
    }
    function shut(w: HyprlandToplevel) {
        Ui.dispatch(`hl.dsp.window.close({ window = "address:0x${w.address}" })`, `closewindow address:0x${w.address}`);
        again.restart();
    }
    Timer { id: again; interval: Theme.still; onTriggered: Hyprland.refreshToplevels() }
    Component.onCompleted: Hyprland.refreshToplevels()

    function fits(w: HyprlandToplevel): bool {
        return `${w.title} ${w.lastIpcObject?.class ?? ""}`.toLowerCase().includes(query.toLowerCase());
    }
    readonly property var match: query === "" ? null : Hyprland.toplevels.values.find(w => w.workspace?.id > 0 && fits(w)) ?? null

    focus: true
    Keys.onPressed: e => {
        const i = ids.indexOf(chosen), turn = { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_Down]: across, [Qt.Key_Up]: -across, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[e.key];
        e.accepted = true;
        if (turn !== undefined) {
            const to = i + turn;
            chosen = ids[Math.abs(turn) === 1 ? (to + ids.length) % ids.length : Math.max(0, Math.min(ids.length - 1, to))];
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            match ? visit(match) : go(chosen);
        } else if (e.key === Qt.Key_Backspace) {
            query = query.slice(0, -1);
        } else if (e.key === Qt.Key_Escape && query !== "") {
            query = "";
        } else if (query === "" && e.text >= "0" && e.text <= "9" && e.text.length === 1) {
            go(Number(e.text) || 10);
        } else if (e.text.length === 1 && e.text >= " " && !(e.modifiers & (Qt.ControlModifier | Qt.MetaModifier))) {
            query += e.text;
        } else {
            e.accepted = false;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.main.wash
        opacity: 0.86
    }
    Image {
        anchors.fill: parent
        source: Theme.main.night ? "../art/topo-night.png" : "../art/topo.png"
        fillMode: Image.PreserveAspectCrop
        opacity: 0.22
        asynchronous: true
    }
    MouseArea {
        anchors.fill: parent
        onClicked: Ui.close()
    }

    // The chart line from star to star.
    Shape {
        id: chart
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        NumberAnimation on opacity { from: 0; to: 1; duration: Theme.drift }
        ShapePath {
            strokeColor: Theme.main.faint
            strokeWidth: 1
            fillColor: "transparent"
            PathPolyline { path: root.ids.map((_, i) => root.spot(i)) }
        }
    }

    Repeater {
        model: ScriptModel { values: [...root.ids] }
        Arrive {
            id: card
            required property int modelData
            required property int index
            readonly property HyprlandWorkspace workspace: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
            readonly property var monitor: workspace?.monitor ?? root.here
            readonly property bool picked: root.target >= 0 ? root.target === modelData : root.chosen === modelData && root.query === ""
            readonly property point at: root.spot(index)
            readonly property real shrink: root.cardWidth / ((monitor?.width ?? 1) / (monitor?.scale ?? 1))

            // Outward from where you are.
            order: Math.min(5, Math.abs(index - root.ids.indexOf(root.current)))
            dx: Math.sign(root.ids.indexOf(root.current) - index) * 6
            dy: 0
            x: at.x - width / 2
            y: at.y - height / 2
            z: root.moving && workspace === root.moving.workspace ? 2 : 1
            width: root.cardWidth
            height: root.cardHeight
            Behavior on x { Glide { duration: Theme.settle } }
            Behavior on y { Glide { duration: Theme.settle } }

            Item {
                anchors.fill: parent
                scale: card.picked ? 1.01 : 1
                Behavior on scale { Glide { duration: Theme.fade } }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: Theme.tile
                    color: Theme.main.wash      // hides the chart line behind it
                    Image {
                        anchors.fill: parent
                        source: `file://${Wall.path}`
                        sourceSize: Qt.size(700, 0)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: card.workspace?.toplevels.values.length ? 0.75 : 0.4
                    }
                }
                Lens {
                    anchors.fill: parent
                    radius: Theme.tile
                    active: card.picked
                    hovered: over.containsMouse
                    pointer: Qt.point(over.mouseX, over.mouseY)
                }
                MouseArea {
                    id: over
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.chosen = card.modelData
                    onClicked: root.go(card.modelData)
                }

                Repeater {
                    model: card.workspace?.toplevels ?? null
                    Item {
                        id: win
                        required property HyprlandToplevel modelData
                        readonly property var o: modelData.lastIpcObject
                        readonly property bool dim: root.query !== "" && !root.fits(modelData)
                        readonly property bool found: root.match === modelData
                        readonly property bool held: root.moving === modelData
                        visible: !!o?.at && !o.hidden
                        x: visible ? (o.at[0] - card.monitor.x) * card.shrink : 0
                        y: visible ? (o.at[1] - card.monitor.y) * card.shrink : 0
                        z: held ? 50 : o?.fullscreen ? 3 : o?.floating ? 2 : 1
                        width: visible ? o.size[0] * card.shrink : 0
                        height: visible ? o.size[1] * card.shrink : 0
                        opacity: dim ? 0.22 : held ? 0.9 : 1
                        scale: held ? 0.94 : 1
                        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
                        Behavior on scale { Glide { duration: Theme.fade } }
                        Behavior on x { enabled: !win.held && !drag.pressed; Glide { duration: Theme.settle } }
                        Behavior on y { enabled: !win.held && !drag.pressed; Glide { duration: Theme.settle } }

                        ClippingRectangle {
                            anchors.fill: parent
                            anchors.margins: 1.5
                            radius: Theme.chip - 2
                            color: Theme.main.wash
                            // A capture ends when its window changes size. Then this starts another, until the size has settled.
                            Loader {
                                id: view
                                anchors.fill: parent
                                sourceComponent: ScreencopyView {
                                    captureSource: win.modelData.wayland
                                    live: true
                                    onHasContentChanged: if (!hasContent) fresh.restart()
                                }
                                Timer {
                                    id: fresh
                                    interval: Theme.linger
                                    onTriggered: {
                                        if (view.item?.hasContent)
                                            return;
                                        view.active = false;
                                        view.active = true;
                                    }
                                }
                            }
                        }
                        Lens {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: Theme.chip - 1
                            active: win.found || drag.containsMouse || win.held
                            hovered: false
                        }
                        Image {
                            z: 1
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.min(10, parent.height * 0.08)
                            width: Math.min(30, parent.width * 0.3)
                            height: width
                            sourceSize: Qt.size(60, 60)
                            asynchronous: true
                            source: {
                                const entry = DesktopEntries.applications.values.length ? DesktopEntries.heuristicLookup(win.o?.class ?? "") : null;     // empty until the list has loaded
                                return entry ? Quickshell.iconPath(entry.icon, true) : "";
                            }
                        }
                        MouseArea {
                            id: drag
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            cursorShape: win.held ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            property point from
                            property point was
                            onEntered: root.chosen = card.modelData
                            onPressed: e => {
                                from = mapToItem(root, e.x, e.y);
                                was = Qt.point(win.x, win.y);
                            }
                            onPositionChanged: e => {
                                if (!(pressedButtons & Qt.LeftButton))
                                    return;
                                const p = mapToItem(root, e.x, e.y);
                                if (!win.held && Math.hypot(p.x - from.x, p.y - from.y) < 8)
                                    return;
                                root.moving = win.modelData;
                                win.x = was.x + p.x - from.x;
                                win.y = was.y + p.y - from.y;
                                const i = root.ids.findIndex((_, i) => Math.abs(p.x - root.spot(i).x) < root.cardWidth / 2 && Math.abs(p.y - root.spot(i).y) < root.cardHeight / 2);
                                root.target = i < 0 ? -1 : root.ids[i];
                            }
                            onReleased: e => {
                                if (win.held) {
                                    const to = root.target;
                                    root.moving = null;
                                    root.target = -1;
                                    if (to > 0 && to !== card.modelData)
                                        root.send(win.modelData, to);
                                    win.x = Qt.binding(() => win.visible ? (win.o.at[0] - card.monitor.x) * card.shrink : 0);
                                    win.y = Qt.binding(() => win.visible ? (win.o.at[1] - card.monitor.y) * card.shrink : 0);
                                } else if (e.button === Qt.MiddleButton) {
                                    root.shut(win.modelData);
                                } else {
                                    root.visit(win.modelData);
                                }
                            }
                        }
                    }
                }
            }
            Num {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.bottom
                anchors.topMargin: 8
                font.pixelSize: Theme.figure
                color: card.picked ? Theme.main.blue : card.modelData === root.current ? Theme.main.ink : Theme.main.sub
                text: card.modelData
            }
        }
    }

    Num {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 34
        font.pixelSize: Theme.display
        font.weight: Font.Normal
        color: root.match || !root.query ? Theme.main.ink : Theme.main.faint
        text: root.query
    }
    Txt {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - 52
        width: Math.min(implicitWidth, root.width * 0.6)
        color: Theme.main.sub
        text: root.match ? root.match.title : ""
    }
}
