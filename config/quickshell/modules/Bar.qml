import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.components

// Floats over the desktop, steps aside for windows, and returns when the pointer touches the top edge.
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: 60
    exclusiveZone: Theme.barTop + Theme.barHeight + 2
    exclusionMode: Prefs.bar === "always" ? ExclusionMode.Normal : ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "rhine-bar"
    mask: Region { item: strip }
    // Off the screen while hidden: Hyprland blurs behind it on every redraw, seen or not.
    visible: shown      // Hyprland fades it, and the blur with it

    // modelData rather than screen below: screen changes as the bar comes and goes.
    readonly property Tone pal: Theme.bar
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
    readonly property bool panelHere: Ui.panel !== "" && !["session", "overview"].includes(Ui.panel) && Ui.panelScreen === modelData
    readonly property bool shown: Prefs.bar === "always" || (Prefs.bar === "aside" && !covered) || panelHere || Shot.showing || hover.hovered || touch.hovered || linger.running

    // True when a window reaches under the bar on the visible workspace.
    readonly property bool covered: {
        const windows = monitor?.activeWorkspace?.toplevels.values ?? [];
        return windows.some(w => {
            const o = w.lastIpcObject;
            if (!o?.at)
                return true;
            return o.at[1] - monitor.y < Theme.barTop + Theme.barHeight && !o.hidden;
        });
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (/^(openwindow|closewindow|movewindow|changefloatingmode|fullscreen|workspace|activewindow|togglegroup)$/.test(event.name))
                settle.restart();
        }
    }
    Timer {
        id: settle
        interval: Theme.still
        onTriggered: Hyprland.refreshToplevels()
    }
    Component.onCompleted: Hyprland.refreshToplevels()
    // Hyprland sends no event while a floating window is dragged, so look again while one is here.
    Timer {
        running: root.monitor?.activeWorkspace?.toplevels.values.some(w => w.lastIpcObject?.floating) ?? false
        interval: Theme.second
        repeat: true
        onTriggered: Hyprland.refreshToplevels()
    }

    // Keeps the bar a moment after the pointer leaves, so a slip does not lose it.
    Timer {
        id: linger
        interval: Theme.linger
    }
    // What is left when the bar is away: the top edge, which brings it back.
    PanelWindow {
        id: edge
        screen: root.modelData
        anchors.top: true
        implicitWidth: Theme.barWidth(root.modelData.width)
        implicitHeight: 2
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "rhine-edge"
        HoverHandler {
            id: touch
            onHoveredChanged: if (!hovered) linger.restart()
        }
        IdleInhibitor {
            window: edge    // always on screen, as this needs
            enabled: Sys.awake
        }
    }

    Item {
        anchors.fill: parent

        HoverHandler {
            id: hover
            onHoveredChanged: if (!hovered) linger.restart()
        }
        Item {
            id: strip
            x: (parent.width - width) / 2
            width: Theme.barWidth(root.width)
            height: Theme.barTop + Theme.barHeight + 4

            Glass {
                id: glass
                pal: root.pal
                width: parent.width
                height: Theme.barHeight
                y: root.shown ? Theme.barTop : Theme.barTop - 8
                radius: Theme.barHeight / 2
                contours: false
                shadow: false
                Behavior on y { Glide { duration: Theme.move } }

                Track {
                    id: lens
                    pal: root.pal
                    radius: height / 2
                    resting: !root.panelHere ? null : Ui.panel === "observatory" ? clockSpot : Ui.panel === "launcher" ? markSpot : Ui.panel === "controls" ? soundSpot : Ui.panel === "music" ? songSpot : null
                }

                // Left: the mark, the constellation, what is playing.
                Row {
                    id: leftSide
                    x: 6
                    height: parent.height
                    spacing: 8

                    Item {
                        id: markSpot
                        width: 50
                        height: 28
                        anchors.verticalCenter: parent.verticalCenter
                        RhineLabLogo {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -0.5
                            width: 52
                            height: 52
                            wordmark: false
                            ink: root.pal.ink
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: lens.look(markSpot, containsMouse)
                            onClicked: Ui.toggle("launcher", markSpot)
                        }
                    }
                    Workspaces {
                        anchors.verticalCenter: parent.verticalCenter
                        pal: root.pal
                        monitor: root.monitor
                    }
                    Row {
                        id: media
                        visible: Media.active
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        IconBtn {
                            anchors.verticalCenter: parent.verticalCenter
                            pal: root.pal
                            bare: true
                            onHoveredChanged: lens.look(this, hovered)
                            size: 13
                            icon: Media.player?.isPlaying ? "pause" : "play"
                            onClicked: Media.player.togglePlaying()
                            onRightClicked: Media.player.next()
                        }
                        // The line being sung, or the title. Opens the player.
                        Item {
                            id: songSpot
                            anchors.verticalCenter: parent.verticalCenter
                            // As long as it likes, up to the clock.
                            width: Math.max(0, Math.min(song.implicitWidth + 20, 270, glass.width / 2 - clockSpot.width / 2 - 8 - leftSide.x - media.x - x))
                            height: 28
                            Txt {
                                id: song
                                property string next: (Prefs.barLyrics && Lyrics.line) || (Media.player?.trackTitle ?? "")
                                onNextChanged: if (root.shown) change.restart(); else text = next
                                Component.onCompleted: text = next
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                pal: root.pal
                                width: parent.width - 20
                                font.italic: true
                                SequentialAnimation {
                                    id: change
                                    NumberAnimation { target: song; property: "opacity"; to: 0; duration: Theme.quick }
                                    ScriptAction { script: song.text = song.next }
                                    NumberAnimation { target: song; property: "opacity"; to: 1; duration: Theme.fade }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onContainsMouseChanged: lens.look(songSpot, containsMouse)
                                onClicked: Ui.toggle("music", songSpot)
                            }
                        }
                    }
                }

                // Middle: the time. Opens the observatory.
                Item {
                    id: clockSpot
                    anchors.centerIn: parent
                    width: time.width + 28
                    height: 28
                    Row {
                        id: time
                        anchors.centerIn: parent
                        spacing: 10
                        Num {
                            id: digits
                            pal: root.pal
                            font.pixelSize: Theme.figure
                            text: Clock.time
                        }
                        Txt {
                            anchors.baseline: digits.baseline
                            pal: root.pal
                            color: root.pal.sub
                            font.italic: true
                            text: Qt.formatDate(Clock.now, "ddd d MMM")
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: lens.look(clockSpot, containsMouse)
                        onClicked: Ui.toggle("observatory", clockSpot)
                    }
                }

                // Right: tray, then the machine.
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Repeater {
                        model: SystemTray.items
                        Item {
                            id: trayIcon
                            required property SystemTrayItem modelData
                            // Apps may name an icon the theme lacks; those get their initial.
                            readonly property string picture: {
                                const name = modelData.icon.match(/^image:\/\/icon\/([^?]+)$/)?.[1];
                                return name ? Quickshell.iconPath(name, true) : modelData.icon;
                            }
                            width: 28
                            height: 28
                            Image {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                sourceSize: Qt.size(32, 32)
                                source: trayIcon.picture
                            }
                            Txt {
                                anchors.centerIn: parent
                                visible: trayIcon.picture === ""
                                pal: root.pal
                                font.weight: Font.Bold
                                text: (trayIcon.modelData.title || trayIcon.modelData.id).charAt(0).toUpperCase()
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onContainsMouseChanged: lens.look(trayIcon, containsMouse)
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    const item = trayIcon.modelData;
                                    if (e.button === Qt.MiddleButton) {
                                        item.secondaryActivate();
                                    } else if (item.hasMenu && (e.button === Qt.RightButton || item.onlyMenu)) {
                                        Ui.trayItem = item;
                                        Ui.trayX = trayIcon.mapToItem(null, 14, 0).x;
                                        Ui.open("tray", "", trayIcon);
                                    } else {
                                        item.activate();
                                    }
                                }
                                onWheel: w => trayIcon.modelData.scroll(w.angleDelta.y, false)
                            }
                        }
                    }
                    IconBtn {
                        // Recording. Click to stop.
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        visible: Shot.recording
                        icon: "circle-stop"
                        tint: root.pal.alert
                        onClicked: Shot.stopRecording()
                    }
                    IconBtn {
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        id: soundSpot
                        icon: Audio.icon
                        onClicked: Ui.toggle("controls", this)
                        onRightClicked: Audio.toggleMute()
                        onScrolled: s => Audio.setVolume(Audio.volume + s * Prefs.scrollStep / 100)
                    }
                    IconBtn {
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        visible: Brightness.available
                        icon: "sun"
                        onClicked: Ui.toggle("controls", this)
                        onScrolled: s => Brightness.set(Brightness.value + s * Prefs.scrollStep / 100)
                    }
                    IconBtn {
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        visible: Bluetooth.defaultAdapter !== null
                        icon: Bluetooth.defaultAdapter?.enabled ? "bluetooth" : "bluetooth-off"
                        tint: Bluetooth.devices.values.some(d => d.connected) ? root.pal.blue : root.pal.ink
                        onClicked: Ui.open("controls", "bluetooth", this)
                    }
                    IconBtn {
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        icon: Net.icon
                        onClicked: Ui.open("controls", "wifi", this)
                    }
                    Item {
                        visible: battery.present
                        id: chargeSpot
                        width: charge.width + 16
                        height: 30
                        Row {
                            id: charge
                            anchors.centerIn: parent
                            spacing: 6
                            Battery {
                                id: battery
                                pal: root.pal
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Txt {
                                anchors.verticalCenter: parent.verticalCenter
                                pal: root.pal
                                color: battery.tint
                                font.pixelSize: Theme.small
                                font.weight: Font.Medium
                                text: Math.round(battery.level * 100)
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onContainsMouseChanged: lens.look(chargeSpot, containsMouse)
                            onClicked: Ui.toggle("controls", chargeSpot)
                        }
                    }
                    IconBtn {
                        id: bell
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        icon: Prefs.dnd ? "bell-off" : "bell"
                        onClicked: Ui.toggle("observatory", this)
                        onRightClicked: Prefs.dnd = !Prefs.dnd
                        Rectangle {
                            visible: Notifs.count > 0 && !Prefs.dnd
                            x: 18
                            y: 7
                            width: 6
                            height: 6
                            radius: width / 2
                            color: root.pal.blue
                        }
                    }
                    IconBtn {
                        pal: root.pal
                        bare: true
                        onHoveredChanged: lens.look(this, hovered)
                        icon: "power"
                        onClicked: Ui.toggle("session", this)
                    }
                }
            }
        }
    }
}
