import QtQuick
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// What is playing: a small card, which widens to the right when there are words. Click a line to jump to it.
Item {
    id: root
    readonly property var player: Media.player
    Component.onCompleted: {
        Lyrics.watchers++;
        wide = Lyrics.lines.length > 0;
        settled = true;
    }
    Component.onDestruction: Lyrics.watchers--
    Connections {
        target: Media
        function onActiveChanged() { if (!Media.active) Ui.close(); }
    }
    // Holds while the next song's words are looked for, so the card does not fold up between songs.
    property bool wide: false
    property bool settled: false
    function fit() {
        if (!Prefs.lyrics || !["none", "looking"].includes(Lyrics.state))
            wide = Lyrics.lines.length > 0;
    }
    Connections {
        target: Lyrics
        function onStateChanged() { root.fit(); }
    }
    Connections {
        target: Prefs
        function onLyricsChanged() { root.fit(); }
    }

    property real at: 0
    Timer {
        running: true
        interval: Theme.second / 2
        repeat: true
        triggeredOnStart: true
        onTriggered: root.at = root.player?.position ?? 0
    }
    function time(s: real): string {
        return `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, "0")}`;
    }

    Panel {
        focus: true
        x: Math.round((parent.width - 860) / 2)
        y: Theme.barTop + Theme.barHeight + 8
        width: root.wide ? 860 : 300
        Behavior on width { enabled: root.settled; Glide { duration: Theme.drift } }
        height: 460

        Arrive {
            x: 30
            y: 30
            width: 240
            height: parent.height - 60
            ClippingRectangle {
                id: cover
                width: 240
                height: 240
                radius: Theme.card
                color: Theme.main.hover
                Icon {
                    anchors.centerIn: parent
                    name: "headphones"
                    size: 40
                    color: Theme.main.faint
                }
                Image {
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(480, 480)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Txt {
                id: title
                y: 256
                width: parent.width
                font.pixelSize: Theme.lead
                font.weight: Font.DemiBold
                text: root.player?.trackTitle ?? ""
            }
            Txt {
                anchors.top: title.bottom
                anchors.topMargin: 2
                width: parent.width
                color: Theme.main.sub
                text: root.player?.trackArtist ?? ""
            }
            Ruler {
                y: 321
                width: parent.width
                value: root.player?.length > 0 ? root.at / root.player.length : 0
                onMoved: v => {
                    Lyrics.seek(v * root.player.length);
                    root.at = v * root.player.length;
                }
            }
            Txt {
                y: 346
                font.pixelSize: Theme.small
                color: Theme.main.faint
                text: root.time(root.at)
            }
            Txt {
                y: 346
                anchors.right: parent.right
                font.pixelSize: Theme.small
                color: Theme.main.faint
                text: root.time(root.player?.length ?? 0)
            }
            Row {
                id: keys
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                spacing: 12
                IconBtn { icon: "skip-back"; opacity: root.player?.canGoPrevious ? 1 : 0.4; onClicked: if (root.player.canGoPrevious) root.player.previous() }
                IconBtn { icon: root.player?.isPlaying ? "pause" : "play"; on: true; size: 20; onClicked: root.player.togglePlaying() }
                IconBtn { icon: "skip-forward"; opacity: root.player?.canGoNext ? 1 : 0.4; onClicked: if (root.player.canGoNext) root.player.next() }
            }
            IconBtn {
                anchors.right: parent.right
                anchors.verticalCenter: keys.verticalCenter
                quiet: true
                icon: "mic-vocal"
                tint: Prefs.lyrics ? Theme.main.blue : Theme.main.faint
                onClicked: Prefs.lyrics = !Prefs.lyrics
            }
        }

        ListView {
            id: verses
            x: 310
            y: 16
            width: 860 - x - 30
            height: parent.height - 32
            clip: true
            interactive: true
            boundsBehavior: Flickable.StopAtBounds
            spacing: 16
            model: Lyrics.lines
            header: Item { width: 1; height: Lyrics.synced ? verses.height * 0.4 : 20 }
            footer: Item { width: 1; height: Lyrics.synced ? verses.height * 0.5 : 20 }

            // Reading ahead by hand holds the list still for a moment.
            property real goal: 0
            function follow(jump = false) {
                if (!Lyrics.synced || rest.running)
                    return;
                const line = itemAtIndex(Math.max(0, Lyrics.current));
                if (!line) {
                    positionViewAtIndex(Math.max(0, Lyrics.current), ListView.Center);
                    return;
                }
                goal = line.y + line.height / 2 - height * 0.42;
                glide.stop();
                if (jump)
                    contentY = goal;
                else if (Math.abs(goal - contentY) > Theme.near)
                    hop.restart();
                else
                    glide.start();
            }
            NumberAnimation {
                id: glide
                target: verses
                property: "contentY"
                to: verses.goal
                duration: Theme.drift
                easing.type: Easing.InOutQuad
            }
            SequentialAnimation {
                id: hop
                NumberAnimation { target: verses; property: "opacity"; to: 0; duration: Theme.quick }
                ScriptAction { script: verses.contentY = verses.goal }
                NumberAnimation { target: verses; property: "opacity"; to: 1; duration: Theme.fade }
            }
            Timer { id: rest; interval: Theme.read; onTriggered: verses.follow() }
            onDraggingChanged: {
                glide.stop();
                rest.restart();
            }
            WheelHandler {
                onWheel: w => {
                    glide.stop();
                    rest.restart();
                    verses.contentY = Math.max(verses.originY, Math.min(verses.originY + verses.contentHeight - verses.height, verses.contentY - w.angleDelta.y * 0.6));
                }
            }
            Connections {
                target: Lyrics
                function onCurrentChanged() { verses.follow(); }
                function onLinesChanged() { Qt.callLater(verses.follow, true); }
            }
            Component.onCompleted: Qt.callLater(follow, true)

            delegate: Item {
                id: verse
                required property int index
                required property var modelData
                readonly property int away: Math.abs(index - Lyrics.current)
                width: verses.width
                height: words.implicitHeight
                opacity: !Lyrics.synced || rest.running || away === 0 ? 1 : away === 1 ? 0.55 : away === 2 ? 0.36 : 0.24
                Behavior on opacity { NumberAnimation { duration: Theme.move } }
                Verse {
                    id: words
                    width: parent.width
                    size: Lyrics.synced ? 24 : 16
                    line: verse.modelData
                    here: verse.away === 0
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: Lyrics.synced && (root.player?.canSeek ?? false)
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        rest.stop();
                        Lyrics.seek(verse.modelData.t);
                    }
                }
            }
        }
    }
}
