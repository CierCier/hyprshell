import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.services
import qs.components

// Search row from the login card over a grid of apps, most used first. The first letter you type
// stands behind the grid in Bodoni. Sums are answered with qalc.
Item {
    id: root
    readonly property string query: field.text.trim()
    readonly property bool sum: /^=/.test(query) || (/^[\d(.√-]/.test(query) && /[-+*\/^%]|\bto\b/.test(query.slice(1)))
    property string answer: ""
    property bool settled: false    // true once the opening wave is over
    Timer {
        running: true
        interval: Theme.drift
        onTriggered: root.settled = true
    }

    readonly property list<DesktopEntry> results: {
        const q = query.toLowerCase(), best = {};
        for (const app of DesktopEntries.applications.values) {
            const score = app.noDisplay ? 0 : q === "" ? 1 : rate(app, q);
            if (score <= 0)
                continue;
            // Some apps are installed twice under one name: show the one that gets used.
            const worth = score + Math.log2(1 + (Prefs.usage[app.id] ?? 0)) * (q === "" ? 10 : 2);
            if (!(best[app.name]?.score >= worth))
                best[app.name] = { app, score: worth };
        }
        const out = Object.values(best);
        return out.sort((a, b) => b.score - a.score || a.app.name.localeCompare(b.app.name)).map(r => r.app);
    }

    function rate(app: DesktopEntry, q: string): real {
        const name = app.name.toLowerCase();
        if (name.startsWith(q))
            return 100;
        if (name.split(/[\s\-_]+/).some(w => w.startsWith(q)))
            return 80;
        if (name.includes(q))
            return 60;
        if (`${app.genericName} ${app.keywords.join(" ")}`.toLowerCase().includes(q))
            return 35;
        // Letters in order, for initials and slips.
        let i = 0;
        for (const c of name)
            if (c === q[i])
                i++;
        return q.length > 1 && i === q.length ? 15 : 0;
    }

    function icon(app: DesktopEntry): string {
        return Quickshell.iconPath(app.icon, true) || Quickshell.iconPath("application-x-executable", true);
    }
    function launch(app: DesktopEntry) {
        Prefs.countLaunch(app.id);
        Ui.launch(app.runInTerminal ? ["kitty", "-e", ...app.command] : app.command, app.workingDirectory);
        Ui.close();
    }
    function accept() {
        if (sum && answer !== "") {
            Quickshell.clipboardText = answer;
            Ui.close();
        } else if (grid.currentIndex >= 0 && grid.currentIndex < results.length) {
            launch(results[grid.currentIndex]);
        }
    }

    // The grid carries its highlight along when results reorder, so put it back once they have.
    function first() {
        grid.currentIndex = -1;
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
    }
    Component.onCompleted: Qt.callLater(first)
    onQueryChanged: {
        Qt.callLater(first);
        answer = "";
        think.stop();
        qalc.running = false;
        if (sum)
            think.restart();
    }
    Timer {
        id: think
        interval: Theme.still
        onTriggered: {
            qalc.asked = root.query;
            // "to -ft" asks for feet alone instead of feet and inches.
            qalc.command = ["qalc", "-t", "-s", "maxdeci 6", root.query.replace(/^=/, "").replace(/\bto\s+(?=[a-z])/i, "to -")];
            qalc.running = true;
        }
    }
    Process {
        id: qalc
        property string asked
        stdout: StdioCollector {
            onStreamFinished: if (qalc.asked === root.query) root.answer = text.trim().split("\n").pop()
        }
    }

    Panel {
        focus: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((parent.height - height) * 0.42)
        width: 720
        height: 520

        Num {
            anchors.right: parent.right
            anchors.rightMargin: 28
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -60
            font.pixelSize: Theme.letter
            font.weight: Font.Normal
            color: Theme.main.ghost
            opacity: root.query && !root.sum ? 0.3 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.fade } }
            text: root.query.charAt(0).toUpperCase() || text
            transform: Translate { id: drift }
            onTextChanged: glide.restart()
            NumberAnimation { id: glide; target: drift; property: "x"; from: 10; to: 0; duration: Theme.settle; easing.type: Theme.ease }
        }

        Field {
            id: field
            focus: true
            x: 28
            y: 28
            width: parent.width - 56
            icon: root.sum ? "calculator" : "search"
            hint: "Search"
            onAccepted: root.accept()
            // The arrows belong to the grid. With Ctrl or Shift, or in a sum, they move in the text.
            onKey: e => {
                const step = { [Qt.Key_Down]: grid.columns, [Qt.Key_Up]: -grid.columns, [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[e.key];
                const tab = e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab;
                if (!step || root.sum || !tab && e.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
                    return;
                grid.currentIndex = Math.max(0, Math.min(grid.count - 1, grid.currentIndex + step));
                e.accepted = true;
            }
        }

        Column {
            anchors.centerIn: parent
            visible: root.sum
            spacing: 6
            Num {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(implicitWidth, 640)
                font.pixelSize: Theme.answer
                font.weight: Font.Normal
                text: root.answer
            }
            Txt {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.answer !== ""
                color: Theme.main.faint
                text: "Enter copies it"
            }
        }

        Item {
            clip: true
            id: view
            x: 20
            y: 96
            width: parent.width - 40
            height: parent.height - 112
            visible: !root.sum
            GridView {
                id: grid
                anchors.fill: parent
                readonly property int columns: 6
                cellWidth: width / columns
                cellHeight: 102
                model: ScriptModel { values: [...root.results] }
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: Theme.fade
                highlight: Item {}      // keeps the scrolling smooth; the lens is its own
                Track {
                    parent: grid.contentItem
                    z: -1
                    inset: 5
                    radius: Theme.tile
                    active: true
                    depth: Theme.main.night ? 0.16 : 0.1
                    resting: grid.currentItem
                }
                delegate: Arrive {
                    id: app
                    // A wave down and away from the search row, on opening only.
                    order: root.settled ? -2 : 1 + Math.floor(index / 6) * 1.6 + index % 6 * 0.7
                    required property int index
                    required property DesktopEntry modelData
                    width: grid.cellWidth
                    height: grid.cellHeight
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 15
                        width: 46
                        height: 46
                        sourceSize: Qt.size(92, 92)
                        asynchronous: true
                        source: root.icon(app.modelData)
                    }
                    Txt {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 69
                        width: parent.width - 20
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: Theme.small
                        font.weight: app.GridView.isCurrentItem ? Font.DemiBold : Font.Normal
                        text: app.modelData.name
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: grid.currentIndex = app.index
                        onClicked: root.launch(app.modelData)
                    }
                }
            }
        }
        Txt {
            anchors.centerIn: view
            visible: !root.sum && grid.count === 0
            color: Theme.main.faint
            font.italic: true
            text: "Nothing by that name"
        }
    }
}
