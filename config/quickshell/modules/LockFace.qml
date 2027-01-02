import QtQuick
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

// The locked screen: the login sky, the moon clock, and a dot for every key of the password.
Item {
    id: root
    required property string name
    readonly property Tone pal: Tone { night: false }
    readonly property real fit: Math.min(1, height / 1000)
    readonly property real margin: Math.max(48, width * 0.05)

    Component.onCompleted: input.forceActiveFocus()

    // Never seen, but a real field, so every layout and input method works.
    TextInput {
        id: input
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        readOnly: Lock.checking
        maximumLength: 512
        onTextEdited: {
            Lock.typed = text;
            Lock.trouble = "";
        }
        onCursorPositionChanged: cursorPosition = length
        onAccepted: Lock.submit()
        onActiveFocusChanged: if (!activeFocus) forceActiveFocus()
        Keys.onPressed: e => {
            if (Idle.asleep) {
                Idle.asleep = false;
                e.accepted = true;
                return;
            }
            // Nothing reports Caps Lock, but a letter that disagrees with Shift gives it away.
            if (/^\p{L}$/u.test(e.text) && e.text.toLowerCase() !== e.text.toUpperCase())
                Lock.caps = (e.text === e.text.toUpperCase()) !== Boolean(e.modifiers & Qt.ShiftModifier);
            else if (e.key === Qt.Key_CapsLock)
                Lock.caps = false;
            if (e.key === Qt.Key_Escape || (e.key === Qt.Key_U && e.modifiers & Qt.ControlModifier)) {
                if (!Lock.checking)
                    Lock.typed = "";
                e.accepted = true;
            }
        }
    }
    // Every screen has its own field, and they all hold the same password.
    Connections {
        target: Lock
        function onTypedChanged() {
            if (input.text !== Lock.typed)
                input.text = Lock.typed;
        }
    }

    Backdrop {
        anchors.fill: parent
        hollow: 190 * root.fit
    }

    // The pointer shows only while it moves.
    MouseArea {
        id: pointer
        property bool still: true
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: still ? Qt.BlankCursor : Qt.ArrowCursor
        onPositionChanged: {
            still = Idle.asleep = false;
            hush.restart();
        }
        Timer { id: hush; interval: Theme.read; onTriggered: pointer.still = true }
    }

    Item {
        id: middle
        width: 400
        height: 400
        x: Math.round((parent.width - width) / 2)
        y: Math.round(parent.height * 0.5 - height / 2)
        scale: root.fit

        Dial {
            id: dial
            pal: root.pal
        }

        // The password, strung along an orbit below the clock.
        Repeater {
            model: 40
            Item {
                id: dot
                required property int index
                readonly property int count: Math.min(40, Lock.typed.length)
                readonly property bool here: index < count
                readonly property real gap: Math.min(4.5, 130 / count)
                // Counted from the bottom of the clock. One that is leaving stays where it was.
                property real turn: 0
                readonly property real want: (index - (count - 1) / 2) * gap
                onWantChanged: place()
                onHereChanged: place()
                function place() {
                    if (!here)
                        return;
                    slide.enabled = opacity > 0;
                    turn = want;
                }
                Behavior on turn { id: slide; Glide { duration: Theme.fade } }
                readonly property real a: turn * Math.PI / 180
                x: 196 + Math.sin(a) * 226
                y: 196 + Math.cos(a) * 226 + (here ? 0 : 5)
                width: 8
                height: 8
                opacity: here ? Lock.checking && !Lock.leaving ? 0.45 : 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.fade } }
                Behavior on y { enabled: !dot.here; NumberAnimation { duration: Theme.fade } }
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.pal.ink
                }
            }
        }
        Txt {
            id: word
            readonly property string say: Lock.trouble || (Lock.caps ? "Caps Lock is on" : "")
            onSayChanged: if (say) text = say
            anchors.horizontalCenter: parent.horizontalCenter
            y: 400 + (Lock.typed ? 52 : 18)
            Behavior on y { Glide {} }
            pal: root.pal
            font.pixelSize: Theme.large
            color: Lock.trouble ? root.pal.alert : root.pal.sub
            opacity: say ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.fade } }
        }
    }

    // The line being sung.
    Txt {
        id: verse
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.875
        width: parent.width - 2 * (root.margin + 300)
        horizontalAlignment: Text.AlignHCenter
        pal: root.pal
        font.family: Theme.serif
        font.italic: true
        font.pixelSize: Theme.verse
        readonly property string want: Prefs.lockMusic ? Lyrics.line : ""
        onWantChanged: turn.restart()
        Component.onCompleted: text = want
        SequentialAnimation {
            id: turn
            NumberAnimation { target: verse; property: "opacity"; to: 0; duration: Theme.quick }
            ScriptAction { script: verse.text = verse.want }
            NumberAnimation { target: verse; property: "opacity"; to: 1; duration: Theme.move }
        }
    }

    // What is playing.
    Arrive {
        order: 6
        x: root.margin
        y: root.height - 44 - height
        width: 290
        height: 64
        visible: Prefs.lockMusic && Media.active
        ClippingRectangle {
            id: cover
            width: 64
            height: 64
            radius: Theme.control
            color: root.pal.hover
            Icon {
                anchors.centerIn: parent
                name: "headphones"
                size: 22
                color: root.pal.faint
            }
            Image {
                anchors.fill: parent
                source: Media.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(128, 128)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Column {
            anchors.left: cover.right
            anchors.leftMargin: 14
            anchors.right: keys.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Txt {
                width: parent.width
                pal: root.pal
                font.weight: Font.DemiBold
                font.pixelSize: Theme.strong
                text: Media.player?.trackTitle ?? ""
            }
            Txt {
                width: parent.width
                color: root.pal.sub
                text: Media.player?.trackArtist ?? ""
            }
        }
        IconBtn {
            id: keys
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            pal: root.pal
            size: 18
            icon: Media.player?.isPlaying ? "pause" : "play"
            onClicked: Media.player.togglePlaying()
        }
    }

    // How much came in, not what, and how much charge is left.
    Arrive {
        order: 6
        x: root.width - root.margin - width
        y: root.height - 44 - height
        Row {
            spacing: 18
            Row {
                visible: Prefs.lockCount && Notifs.count > 0
                spacing: 7
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: Prefs.dnd ? "bell-off" : "bell"
                    size: 16
                    color: root.pal.ink
                }
                Num {
                    anchors.verticalCenter: parent.verticalCenter
                    pal: root.pal
                    font.pixelSize: Theme.lead
                    text: Notifs.count
                }
            }
            Row {
                visible: charge.present
                spacing: 7
                Battery {
                    id: charge
                    anchors.verticalCenter: parent.verticalCenter
                    pal: root.pal
                }
                Num {
                    anchors.verticalCenter: parent.verticalCenter
                    pal: root.pal
                    color: charge.tint
                    font.pixelSize: Theme.lead
                    text: Math.round(charge.level * 100)
                }
            }
        }
    }

    // The desktop, going out of focus on the way in and coming back on the way out.
    Image {
        id: desktop
        anchors.fill: parent
        source: root.name ? Lock.picture(root.name) : ""
        asynchronous: false
        cache: false
        visible: opacity > 0
        NumberAnimation on opacity { to: 0; duration: Theme.drift; easing.type: Easing.InOutQuad }
        NumberAnimation { id: back; target: desktop; property: "opacity"; to: 1; duration: Theme.settle; easing.type: Easing.InOutQuad }
        Connections {
            target: Lock
            function onLeavingChanged() { if (Lock.leaving) back.start(); }
        }
    }
}
