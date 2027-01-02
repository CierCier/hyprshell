import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// Everything you have copied. Type to search, also inside images. Enter pastes, Shift+Enter only copies.
Item {
    id: root
    readonly property var item: Clip.items[grid.currentIndex] ?? null
    readonly property list<var> kinds: [["", "All"], ["text", "Text"], ["link", "Links"], ["image", "Images"], ["files", "Files"], ["color", "Colours"], ["pinned", "Pinned"]]
    readonly property bool tiles: Clip.kind === "image"
    property bool editing: false
    property string whole: ""       // the full text of the selected entry
    property bool settled: false

    Component.onCompleted: {
        Clip.query = "";
        Clip.kind = "";
        Clip.failed = false;
        Clip.list();
    }
    Timer { running: true; interval: Theme.drift; onTriggered: root.settled = true }

    property int keep: -1           // the entry to stay on when the list changes
    property int wanted: -1         // the entry to edit once its whole text is here
    onItemChanged: {
        editing = false;
        wanted = -1;
        if (!item)
            return;
        if (!seen || seen.id === item.id)
            show();
        else
            turn.restart();
    }
    property var seen: null         // the entry in the preview, which follows softly
    function show() {
        seen = item;
        whole = item?.head ?? "";
        if (item && ["text", "link"].includes(item.kind) && item.size > 600)
            fetch.restart();
    }
    SequentialAnimation {
        id: turn
        NumberAnimation { target: face; property: "opacity"; to: 0; duration: Theme.touch }
        ScriptAction { script: root.show() }
        NumberAnimation { target: face; property: "opacity"; to: 1; duration: Theme.quick }
    }
    Timer { id: fetch; interval: Theme.still; onTriggered: if (root.item) Clip.send("full", { id: root.item.id }) }
    Connections {
        target: Clip
        function onFilled(id, text) {
            if (id !== root.item?.id || root.editing)
                return;
            if (root.seen?.id !== id) {
                turn.complete();
                root.show();
            }
            root.whole = text;
            if (root.wanted === id) {
                root.editing = true;
                words.forceActiveFocus();
            }
        }
        // While you edit, the list waits.
        function onArrived() { if (!root.editing) root.refresh(); }
        function onWrote(id) { root.keep = id; }
        function onListed() {
            const i = Clip.items.findIndex(x => x.id === root.keep);
            root.keep = -1;
            grid.currentIndex = -1;
            grid.currentIndex = Math.max(0, i);
            if (i < 0)
                grid.positionViewAtBeginning();
        }
    }

    function refresh() {
        keep = item?.id ?? -1;
        Clip.list();
    }
    function step(by: int) {
        grid.currentIndex = Math.max(0, Math.min(grid.count - 1, grid.currentIndex + by));
    }
    function tab(by: int) {
        const i = kinds.findIndex(k => k[0] === Clip.kind);
        Clip.kind = kinds[(i + by + kinds.length) % kinds.length][0];
    }
    function pin() {
        keep = item.id;
        Clip.act("pin", item.id);
    }
    function erase(i = grid.currentIndex) {
        keep = i === grid.currentIndex ? (Clip.items[i + 1] ?? Clip.items[i - 1])?.id ?? -1 : item?.id ?? -1;
        Clip.act("delete", Clip.items[i].id);
    }
    function launch() {
        const at = { link: item.head.trim(), image: item.path, files: item.files?.[0]?.path }[item.kind];
        if (at) {
            Ui.launch(["xdg-open", at]);
            Ui.close();
        }
    }
    function edit() {
        if (item.kind === "image") {
            Shot.edit(item.path);
        } else if (item.kind !== "files") {
            wanted = item.id;
            Clip.send("full", { id: item.id });
        }
    }
    function save() {
        Clip.send("edit", { id: item.id, text: words.text });
        editing = false;
        field.input.forceActiveFocus();
    }
    function ago(t: real): string {
        const s = Date.now() / 1000 - t;
        return s < 60 ? "just now" : s < 3600 ? `${Math.floor(s / 60)} min ago` : s < 86400 ? `${Math.floor(s / 3600)} h ago` : s < 604800 ? Qt.formatDateTime(new Date(t * 1000), "dddd HH:mm") : Qt.formatDate(new Date(t * 1000), "d MMMM");
    }
    function bytes(n: real): string {
        return n < 1000 ? `${n} B` : n < 1e6 ? `${Math.round(n / 1000)} KB` : `${(n / 1e6).toFixed(1)} MB`;
    }
    function glyph(x: var): string {
        return ({ link: "link", image: "image", color: "palette", files: x.files?.length > 1 ? "folder" : x.files?.[0]?.dir ? "folder" : "file" })[x.kind] ?? (x.code ? "code" : "type");
    }
    function named(x: var): string {
        if (x.kind === "files")
            return x.files[0].name + (x.files.length > 1 ? ` and ${x.files.length - 1} more` : "");
        if (x.kind === "image")
            return x.words.replace(/\s+/g, " ").trim() || `Image, ${x.width} × ${x.height}`;
        return x.head.trim().replace(/\s+/g, " ").replace(/^https?:\/\/(www\.)?/, x.kind === "link" ? "" : "$&");
    }

    Panel {
        id: panel
        focus: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - height) * 0.42)
        width: 940
        height: 580

        Field {
            id: field
            focus: true
            x: 24
            y: 24
            width: parent.width - 48
            icon: "search"
            hint: "Search what you copied"
            onTextChanged: Clip.query = text.trim()
            onAccepted: if (root.item) Clip.use(root.item.id, true)
            onKey: e => {
                const ctrl = e.modifiers & Qt.ControlModifier;
                const across = root.tiles ? grid.across : 1;
                e.accepted = true;
                if (e.key === Qt.Key_Down)
                    root.step(across);
                else if (e.key === Qt.Key_Up)
                    root.step(-across);
                else if (root.tiles && !(e.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) && (e.key === Qt.Key_Left || e.key === Qt.Key_Right))
                    root.step(e.key === Qt.Key_Left ? -1 : 1);
                else if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp)
                    root.step(e.key === Qt.Key_PageUp ? -8 : 8);
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab)
                    root.tab(e.key === Qt.Key_Tab ? 1 : -1);
                else if (!root.item)
                    e.accepted = false;
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && e.modifiers & Qt.ShiftModifier)
                    Clip.use(root.item.id, false);
                else if (e.key === Qt.Key_Delete && input.cursorPosition === input.length)
                    root.erase();
                else if (ctrl && e.key === Qt.Key_C && input.selectedText === "") {
                    if (words.visible && words.selectedText) {
                        Quickshell.clipboardText = words.selectedText;
                        Ui.close();
                    } else {
                        Clip.use(root.item.id, false);
                    }
                }
                else if (ctrl && e.key === Qt.Key_P)
                    root.pin();
                else if (ctrl && e.key === Qt.Key_E)
                    root.edit();
                else if (ctrl && e.key === Qt.Key_O)
                    root.launch();
                else
                    e.accepted = false;
            }
        }

        Track {
            id: kindLens
            radius: Theme.control
            active: true
        }
        Row {
            x: 24
            y: 84
            spacing: 2
            Repeater {
                model: root.kinds
                Item {
                    id: tab
                    required property var modelData
                    readonly property bool on: Clip.kind === modelData[0]
                    width: name.implicitWidth + 24
                    height: 28
                    onOnChanged: if (on) kindLens.resting = tab
                    Component.onCompleted: if (on) kindLens.resting = tab
                    Txt {
                        id: name
                        anchors.centerIn: parent
                        font.weight: Font.Medium
                        color: tab.on ? Theme.main.blue : over.containsMouse ? Theme.main.ink : Theme.main.sub
                        text: tab.modelData[1]
                    }
                    MouseArea {
                        id: over
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (!root.editing) Clip.kind = tab.modelData[0]
                    }
                }
            }
        }
        IconBtn {
            // Pinned entries stay. The first press arms it, the second clears.
            id: clear
            property bool armed: false
            anchors.right: parent.right
            anchors.rightMargin: 24
            y: 83
            size: 14
            quiet: !armed
            icon: armed ? "check" : "trash-2"
            tint: armed ? Theme.main.alert : Theme.main.faint
            onClicked: {
                if (armed) {
                    Clip.send("clear");
                    Clip.list();
                }
                armed = !armed;
            }
            onHoveredChanged: if (!hovered) armed = false
            Txt {
                anchors.right: parent.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                visible: clear.armed
                font.pixelSize: Theme.small
                color: Theme.main.alert
                text: "Press again to clear all but pinned"
            }
        }

        Item {
            clip: true
            id: view
            x: 18
            y: 124
            width: 438
            height: parent.height - y - 14
            GridView {
                id: grid
                anchors.fill: parent
                readonly property int across: root.tiles ? 3 : 1
                cellWidth: width / across
                cellHeight: root.tiles ? 104 : 50
                model: ScriptModel {
                    values: Clip.items
                    objectProp: "id"
                }
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: Theme.fade
                highlight: Item {}      // keeps the scrolling smooth; the lens is its own
                Track {
                    parent: grid.contentItem
                    z: -1
                    inset: 4
                    radius: Theme.control
                    active: true
                    depth: Theme.main.night ? 0.16 : 0.1
                    resting: grid.currentItem
                }
                delegate: Arrive {
                    id: entry
                    required property int index
                    required property var modelData
                    order: root.settled ? -2 : Math.min(index, 9) * 0.8
                    width: grid.cellWidth
                    height: grid.cellHeight

                    ClippingRectangle {
                        id: thumb
                        visible: entry.modelData.kind === "image"
                        x: root.tiles ? 11 : 12
                        y: root.tiles ? 11 : 8
                        width: root.tiles ? parent.width - 22 : 52
                        height: root.tiles ? parent.height - 22 : 34
                        radius: root.tiles ? 10 : 8
                        color: "transparent"
                        Image {
                            anchors.fill: parent
                            source: thumb.visible ? `file://${entry.modelData.path}` : ""
                            sourceSize: Qt.size(260, 0)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Rectangle {
                        id: swatch
                        visible: entry.modelData.kind === "color"
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        height: 20
                        radius: Theme.chip
                        color: visible ? root.paint(entry.modelData.head) : "transparent"
                        border.width: 1
                        border.color: Theme.main.line
                    }
                    Icon {
                        visible: !thumb.visible && !swatch.visible
                        x: 20
                        anchors.verticalCenter: parent.verticalCenter
                        name: root.glyph(entry.modelData)
                        color: entry.GridView.isCurrentItem ? Theme.main.blue : Theme.main.faint
                    }
                    Txt {
                        visible: !root.tiles
                        anchors.left: parent.left
                        anchors.leftMargin: thumb.visible ? 76 : 50
                        anchors.right: pinned.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: entry.modelData.code ? "IBM Plex Mono" : Theme.sans
                        font.pixelSize: entry.modelData.code ? 12 : 13
                        text: root.named(entry.modelData)
                    }
                    Icon {
                        id: pinned
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.modelData.pinned && !root.tiles
                        size: 13
                        name: "pin"
                        color: Theme.main.blue
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onPositionChanged: if (!root.editing) grid.currentIndex = entry.index
                        onClicked: e => root.editing ? undefined : e.button === Qt.MiddleButton ? root.erase(entry.index) : Clip.use(entry.modelData.id, true)
                    }
                }
            }
        }
        Txt {
            anchors.centerIn: view
            visible: grid.count === 0
            color: Theme.main.faint
            font.italic: true
            text: Clip.query ? "Nothing copied matches" : "Nothing here yet"
        }

        Rectangle {
            x: 470
            y: 132
            width: 1
            height: parent.height - y - 28
            color: Theme.main.line
        }

        // What is selected, in full.
        Item {
            id: preview
            x: 490
            y: 130
            width: parent.width - x - 24
            height: parent.height - y - 24
            enabled: root.item !== null
            opacity: enabled ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.touch } }

            Item {
                id: face
                width: parent.width
                height: parent.height - 52

                Image {
                    id: picture
                    visible: root.seen?.kind === "image"
                    anchors.fill: parent
                    source: visible ? `file://${root.seen.path}` : ""
                    sourceSize: Qt.size(1200, 0)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    mipmap: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.quick } }
                }
                Flickable {
                    id: pages
                    anchors.fill: parent
                    visible: ["text", "link"].includes(root.seen?.kind ?? "") || root.editing
                    contentHeight: words.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    TextEdit {
                        id: words
                        width: pages.width
                        readOnly: !root.editing
                        selectByMouse: true
                        activeFocusOnPress: root.editing     // the keyboard stays with the search field
                        persistentSelection: true
                        wrapMode: TextEdit.Wrap
                        textFormat: TextEdit.PlainText
                        color: Theme.main.ink
                        selectionColor: Theme.main.blue
                        selectedTextColor: Theme.main.overBlue
                        font.family: root.seen?.code ? "IBM Plex Mono" : Theme.sans
                        font.pixelSize: root.seen?.code ? 12 : root.whole.length < 90 && root.seen?.kind === "text" ? 20 : 14
                        text: root.editing ? root.whole : root.whole.slice(0, 40000)     // a preview need not hold all of it
                        onCursorRectangleChanged: {
                            if (!root.editing)
                                return;
                            if (cursorRectangle.y < pages.contentY)
                                pages.contentY = cursorRectangle.y;
                            else if (cursorRectangle.y + cursorRectangle.height > pages.contentY + pages.height)
                                pages.contentY = cursorRectangle.y + cursorRectangle.height - pages.height;
                        }
                        Keys.onPressed: e => {
                            if (!root.editing)
                                return;
                            if (e.key === Qt.Key_Escape) {
                                root.editing = false;
                                text = Qt.binding(() => root.editing ? root.whole : root.whole.slice(0, 40000));
                                field.input.forceActiveFocus();
                                root.refresh();
                                e.accepted = true;
                            } else if (e.modifiers & Qt.ControlModifier && (e.key === Qt.Key_Return || e.key === Qt.Key_S)) {
                                root.save();
                                e.accepted = true;
                            }
                        }
                    }
                }
                // A colour, and the other ways to write it.
                Column {
                    visible: root.seen?.kind === "color" && !root.editing
                    anchors.centerIn: parent
                    spacing: 6
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 148
                        height: 148
                        radius: width / 2
                        color: parent.visible ? root.paint(root.seen.head) : "transparent"
                        border.width: 1
                        border.color: Theme.main.line
                    }
                    Item { width: 1; height: 12 }
                    Repeater {
                        model: root.seen?.kind === "color" ? root.spellings(root.paint(root.seen.head)) : []
                        Choice {
                            required property string modelData
                            width: 260
                            height: 32
                            icon: "copy"
                            label: modelData
                            onClicked: {
                                Quickshell.clipboardText = modelData;
                                Ui.close();
                            }
                        }
                    }
                }
                ListView {
                    anchors.fill: parent
                    visible: root.seen?.kind === "files"
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.seen?.files ?? []
                    delegate: Item {
                        id: file
                        required property var modelData
                        readonly property bool seen: /\.(png|jpe?g|webp|gif|bmp|svg)$/i.test(modelData.name) && !modelData.gone
                        width: ListView.view.width
                        height: seen ? 74 : 44
                        opacity: modelData.gone ? 0.5 : 1
                        ClippingRectangle {
                            visible: file.seen
                            anchors.verticalCenter: parent.verticalCenter
                            width: 92
                            height: 62
                            radius: Theme.chip
                            color: "transparent"
                            Image {
                                anchors.fill: parent
                                source: file.seen ? `file://${encodeURI(file.modelData.path).replace(/#/g, "%23").replace(/\?/g, "%3F")}` : ""
                                sourceSize: Qt.size(184, 0)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                        Icon {
                            visible: !file.seen
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            name: file.modelData.dir ? "folder" : "file"
                            color: Theme.main.sub
                        }
                        Column {
                            x: file.seen ? 106 : 34
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - x
                            Txt { width: parent.width; text: file.modelData.name; font.strikeout: file.modelData.gone }
                            Txt {
                                width: parent.width
                                font.pixelSize: Theme.tiny
                                color: Theme.main.faint
                                elide: Text.ElideLeft
                                text: file.modelData.gone ? "No longer there" : file.modelData.path.replace(/\/[^\/]+\/?$/, "")
                            }
                        }
                    }
                }
            }

            Txt {
                anchors.left: parent.left
                anchors.right: acts.left
                anchors.rightMargin: 10
                anchors.verticalCenter: acts.verticalCenter
                font.pixelSize: Theme.small
                color: Theme.main.faint
                text: !root.item ? "" : Clip.failed ? "That could not be copied" : root.editing ? "Ctrl+Enter saves" : [root.ago(root.item.used), root.item.kind === "image" ? `${root.item.width} × ${root.item.height}` : root.item.lines > 1 && root.item.kind === "text" ? `${root.item.lines} lines` : "", root.item.size > 1000 ? root.bytes(root.item.size) : ""].filter(x => x).join(", ")
            }
            Row {
                id: acts
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 8
                IconBtn {
                    visible: root.editing
                    icon: "check"
                    on: true
                    onClicked: root.save()
                }
                IconBtn {
                    visible: root.item?.kind === "image" && root.item.words !== ""
                    icon: "scan-text"
                    onClicked: Clip.use(root.item.id, false, true)
                }
                IconBtn {
                    visible: root.item?.kind !== "files" && !root.editing
                    icon: "pencil"
                    onClicked: root.edit()
                }
                IconBtn {
                    visible: ["link", "image", "files"].includes(root.item?.kind ?? "")
                    icon: "external-link"
                    onClicked: root.launch()
                }
                IconBtn {
                    icon: "copy"
                    onClicked: Clip.use(root.item.id, false)
                }
                IconBtn {
                    icon: "pin"
                    on: !!root.item?.pinned
                    onClicked: root.pin()
                }
                IconBtn {
                    icon: "trash-2"
                    onClicked: root.erase()
                }
            }
        }
    }

    // Qt reads #rrggbbaa as #aarrggbb and knows no rgb() or hsl().
    function paint(text: string): color {
        const t = text.trim();
        if (t[0] === "#") {
            const h = t.length < 6 ? t.slice(1).replace(/./g, "$&$&") : t.slice(1);
            return "#" + h.slice(6) + h.slice(0, 6);
        }
        const parts = t.match(/[\d.]+%?/g) ?? [], n = parts.map(v => v.endsWith("%") ? parseFloat(v) / 100 : parseFloat(v));
        const a = n[3] ?? 1;
        return /^hsl/i.test(t) ? Qt.hsla((n[0] % 360) / 360, n[1], n[2], a) : Qt.rgba(...n.slice(0, 3).map((v, i) => parts[i].endsWith("%") ? v : v / 255), a);
    }
    function spellings(c: color): list<string> {
        const b = v => Math.round(v * 255), hex = v => b(v).toString(16).padStart(2, "0");
        const solid = c.a > 0.998, a = solid ? "" : ` / ${Math.round(c.a * 100)}%`;
        return [`#${hex(c.r)}${hex(c.g)}${hex(c.b)}${solid ? "" : hex(c.a)}`, `rgb(${b(c.r)} ${b(c.g)} ${b(c.b)}${a})`,
            `hsl(${Math.max(0, Math.round(c.hslHue * 360))} ${Math.round(c.hslSaturation * 100)}% ${Math.round(c.hslLightness * 100)}%${a})`];
    }
}
