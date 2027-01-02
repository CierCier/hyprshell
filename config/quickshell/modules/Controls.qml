import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.theme
import qs.services
import qs.components

// The access card, opened up: switches, levels, and a page each for networks, devices and sound.
Item {
    id: root
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter

    Component.onCompleted: Sys.watching = true
    Component.onDestruction: {
        Sys.watching = false;
    }

    function duration(seconds: real): string {
        const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60);
        return h > 0 ? `${h} h ${m} min` : `${m} min`;
    }

    Panel {
        id: panel
        focus: true
        x: (root.width + Theme.barWidth(root.width)) / 2 - width
        y: Theme.barTop + Theme.barHeight + 8
        width: 380
        height: (Ui.page === "" ? home.height : 430) + 44
        Behavior on height { Glide { duration: Theme.move } }
        Keys.onEscapePressed: Ui.page === "" ? Ui.close() : Ui.page = ""

        Column {
            id: home
            // Pages fade across, leaning the way their arrows point.
            readonly property bool here: Ui.page === ""
            x: here ? 22 : 14
            y: 22
            width: panel.width - 44
            spacing: 16
            opacity: here ? 1 : 0
            visible: opacity > 0
            enabled: here
            Behavior on x { Glide { duration: Theme.move } }
            Behavior on opacity { NumberAnimation { duration: Theme.fade } }

            Arrive {
                width: parent.width
                height: 60
                Avatar {
                    id: avatar
                    width: 60
                    height: 60
                }
                Column {
                    anchors.left: avatar.right
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Txt {
                        font.pixelSize: Theme.title
                        font.weight: Font.Bold
                        font.letterSpacing: -0.6
                        text: Quickshell.env("USER")
                    }
                    Txt {
                        visible: root.battery?.isPresent ?? false
                        font.pixelSize: Theme.small
                        color: Theme.main.sub
                        text: {
                            const b = root.battery, level = `${Math.round((b?.percentage ?? 0) * 100)}%`;
                            if (UPower.onBattery)
                                return b.timeToEmpty > 0 ? `${level}, ${root.duration(b.timeToEmpty)} left` : level;
                            return b?.timeToFull > 0 ? `${level}, full in ${root.duration(b.timeToFull)}` : `${level}, plugged in`;
                        }
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    IconBtn { size: 17; icon: Prefs.night ? "sun" : "moon"; tint: Theme.main.sub; onClicked: Prefs.night = !Prefs.night }
                    IconBtn { size: 17; icon: "image"; tint: Theme.main.sub; onClicked: Ui.open("walls") }
                    IconBtn { size: 17; icon: "settings"; tint: Theme.main.sub; onClicked: Ui.open("settings") }
                    IconBtn { size: 17; icon: "power"; tint: Theme.main.sub; onClicked: Ui.open("session") }
                }
            }

            Grid {
                width: parent.width
                columns: 2
                spacing: 10
                readonly property real cell: (width - spacing) / 2

                Tile {
                    order: 1
                    width: parent.cell
                    icon: Net.icon
                    label: !Networking.wifiEnabled ? "Wi-Fi off" : Net.current?.name ?? "Wi-Fi"
                    on: Networking.wifiEnabled
                    more: true
                    onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    onOpened: Ui.page = "wifi"
                }
                Tile {
                    order: 2
                    width: parent.cell
                    visible: root.adapter !== null
                    icon: on ? "bluetooth" : "bluetooth-off"
                    label: Bluetooth.devices.values.find(d => d.connected)?.name ?? "Bluetooth"
                    on: root.adapter?.enabled ?? false
                    more: true
                    onClicked: root.adapter.enabled = !root.adapter.enabled
                    onOpened: Ui.page = "bluetooth"
                }
                Tile {
                    order: 3
                    width: parent.cell
                    icon: on ? "bell-off" : "bell"
                    label: "Do not disturb"
                    on: Prefs.dnd
                    onClicked: Prefs.dnd = !Prefs.dnd
                }
                Tile {
                    order: 4
                    width: parent.cell
                    icon: "sunset"
                    label: "Night light"
                    on: Sys.warm
                    onClicked: Sys.warm = !Sys.warm
                }
                Tile {
                    order: 5
                    width: parent.cell
                    icon: "coffee"
                    label: "Stay awake"
                    on: Sys.awake
                    onClicked: Sys.awake = !Sys.awake
                }
                Tile {
                    order: 6
                    width: parent.cell
                    visible: Sys.profile !== ""
                    icon: ({ quiet: "leaf", "low-power": "leaf", performance: "zap" })[Sys.profile] ?? "gauge"
                    steps: true
                    label: Sys.profile.charAt(0).toUpperCase() + Sys.profile.slice(1)
                    onClicked: Sys.nextProfile()
                }
            }

            Column {
                width: parent.width
                spacing: 2
                Level {
                    order: 7
                    width: parent.width
                    icon: Audio.icon
                    value: Audio.volume
                    dim: Audio.muted
                    more: true
                    onMoved: v => Audio.setVolume(v)
                    onToggled: Audio.toggleMute()
                    onOpened: Ui.page = "audio"
                }
                Level {
                    order: 8
                    width: parent.width
                    visible: Audio.source !== null
                    icon: Audio.micMuted ? "mic-off" : "mic"
                    value: Audio.micVolume
                    dim: Audio.micMuted
                    more: true
                    onMoved: v => Audio.setMic(v)
                    onToggled: Audio.toggleMic()
                    onOpened: Ui.page = "audio"
                }
                Level {
                    order: 9
                    width: parent.width
                    visible: Brightness.available
                    icon: "sun"
                    value: Brightness.value
                    spaced: true
                    onMoved: v => Brightness.set(v)
                }
            }

            Arrive {
                order: 10
                Row {
                    opacity: Sys.temperature > 0 ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.settle } }
                    spacing: 7
                    Icon { name: "fan"; size: 14; color: Theme.main.faint; anchors.verticalCenter: parent.verticalCenter }
                    Txt {
                        font.pixelSize: Theme.small
                        color: Theme.main.sub
                        text: Sys.fans.some(f => f > 0) ? Sys.fans.join(" / ") + " rpm" : "Fans off"
                    }
                    Item { width: 8; height: 1 }
                    Icon { name: "thermometer"; size: 14; color: Theme.main.faint; anchors.verticalCenter: parent.verticalCenter }
                    Txt { font.pixelSize: Theme.small; color: Theme.main.sub; text: `${Sys.temperature}°` }
                }
            }
        }

        Item {
            id: pages
            readonly property bool here: Ui.page !== ""
            property string shown: Ui.page    // kept while the page slides away
            Connections {
                target: Ui
                function onPageChanged() {
                    if (Ui.page !== "")
                        pages.shown = Ui.page;
                }
            }
            x: here ? 22 : 30
            y: 22
            width: panel.width - 44
            height: 430
            opacity: here ? 1 : 0
            visible: opacity > 0
            enabled: here
            onVisibleChanged: if (!visible && !here) shown = ""
            Behavior on x { Glide { duration: Theme.move } }
            Behavior on opacity { NumberAnimation { duration: Theme.fade } }

            IconBtn {
                x: -4
                size: 17
                icon: "arrow-left"
                onClicked: Ui.page = ""
            }
            Num {
                x: 38
                y: 1
                font.pixelSize: Theme.title
                text: ({ wifi: "Wi-Fi", bluetooth: "Bluetooth", audio: "Sound" })[pages.shown] ?? ""
            }
            Loader {
                y: 44
                x: -8
                width: parent.width + 16
                height: parent.height - 44
                sourceComponent: ({ wifi: wifiPage, bluetooth: bluetoothPage, audio: audioPage })[pages.shown] ?? null
            }
        }
    }

    Component {
        id: wifiPage
        Item {
            id: wifi
            property var asking: null    // the network waiting for a password
            property string trouble: ""

            Component.onCompleted: if (Net.wifi) Net.wifi.scannerEnabled = true
            Component.onDestruction: if (Net.wifi) Net.wifi.scannerEnabled = false

            Item {
                clip: true
                anchors.fill: parent
                ListView {
                    id: nets
                    anchors.fill: parent
                    boundsBehavior: Flickable.StopAtBounds
                    Track {
                        id: netLens
                        parent: nets.contentItem
                        z: -1
                        radius: Theme.row
                    }
                    model: ScriptModel {
                        values: [...(Net.wifi?.networks.values ?? [])].filter(n => n.name).sort((a, b) => b.connected - a.connected || b.known - a.known || Math.round(b.signalStrength * 4) - Math.round(a.signalStrength * 4) || a.name.localeCompare(b.name))    // in steps, or the list never sits still
                    }
                    delegate: Column {
                        id: entry
                        required property var modelData
                        readonly property bool asked: wifi.asking === modelData
                        width: ListView.view.width

                        Connections {
                            target: entry.modelData
                            function onConnectionFailed(reason) {
                                wifi.trouble = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout ? "That password did not work" : "Could not connect";
                                wifi.asking = entry.modelData;
                            }
                        }
                        Choice {
                            width: parent.width
                            onHoveredChanged: netLens.look(this, hovered)
                            icon: Net.bars(entry.modelData.signalStrength)
                            label: entry.modelData.name
                            current: entry.modelData.connected
                            note: entry.modelData.connected ? "Connected" : entry.modelData.stateChanging ? "Connecting" : entry.modelData.known ? "Saved" : ""
                            onClicked: {
                                const n = entry.modelData;
                                wifi.trouble = "";
                                if (n.connected)
                                    n.disconnect();
                                else if (n.known || n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe)
                                    n.connect();
                                else
                                    wifi.asking = entry.asked ? null : n;
                            }
                            onRightClicked: if (entry.modelData.known) entry.modelData.forget()
                        }
                        Field {
                            visible: entry.asked
                            x: 8
                            width: parent.width - 16
                            icon: "lock"
                            hint: wifi.trouble || "Password"
                            secret: true
                            onVisibleChanged: if (visible) input.forceActiveFocus()
                            onAccepted: {
                                entry.modelData.connectWithPsk(text);
                                text = "";
                                wifi.asking = null;
                            }
                        }
                    }
                }
            }
            Txt {
                anchors.centerIn: parent
                visible: !Networking.wifiEnabled
                color: Theme.main.faint
                font.italic: true
                text: "Wi-Fi is off"
            }
        }
    }
    Component {
        id: bluetoothPage
        Item {
            property BluetoothAdapter searching: null    // set only if this page began the search
            Component.onCompleted: {
                if (root.adapter?.enabled && !root.adapter.discovering) {
                    searching = root.adapter;
                    searching.discovering = true;
                }
            }
            Component.onDestruction: if (searching) searching.discovering = false
            Item {
                clip: true
                anchors.fill: parent
                ListView {
                    id: devices
                    anchors.fill: parent
                    boundsBehavior: Flickable.StopAtBounds
                    Track {
                        id: deviceLens
                        parent: devices.contentItem
                        z: -1
                        radius: Theme.row
                    }
                    model: ScriptModel {
                        values: [...Bluetooth.devices.values].filter(d => d.paired || d.deviceName).sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))
                    }
                    delegate: Choice {
                        required property BluetoothDevice modelData
                        readonly property string kind: modelData.icon
                        width: ListView.view.width
                        onHoveredChanged: deviceLens.look(this, hovered)
                        icon: /head|audio/.test(kind) ? "headphones" : /keyboard/.test(kind) ? "keyboard" : /mouse|tablet/.test(kind) ? "mouse" : /phone/.test(kind) ? "smartphone" : "bluetooth"
                        label: modelData.name
                        current: modelData.connected
                        note: modelData.pairing ? "Pairing" : modelData.state === BluetoothDeviceState.Connecting ? "Connecting" : modelData.connected ? (modelData.batteryAvailable ? `${Math.round(modelData.battery * 100)}%` : "Connected") : modelData.paired ? "Paired" : ""
                        onClicked: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
                        onRightClicked: if (modelData.paired) modelData.forget()
                    }
                }
            }
            Txt {
                anchors.centerIn: parent
                visible: !(root.adapter?.enabled ?? false)
                color: Theme.main.faint
                font.italic: true
                text: "Bluetooth is off"
            }
        }
    }
    Component {
        id: audioPage
        Item {
            clip: true
            Flickable {
                anchors.fill: parent
                contentHeight: nodes.height
                boundsBehavior: Flickable.StopAtBounds
                Track {
                    id: nodeLens
                    parent: nodes.parent
                    z: -1
                    radius: Theme.row
                }
                Column {
                    id: nodes
                    width: parent.width
                    Txt { leftPadding: 12; bottomPadding: 4; font.pixelSize: Theme.small; color: Theme.main.faint; text: "Output" }
                    Repeater {
                        model: Audio.sinks
                        Choice {
                            required property PwNode modelData
                            width: nodes.width
                            onHoveredChanged: nodeLens.look(this, hovered)
                            icon: /head|ear|bud/i.test(label) ? "headphones" : "speaker"
                            label: Audio.label(modelData)
                            current: Audio.sink === modelData
                            onClicked: Pipewire.preferredDefaultAudioSink = modelData
                        }
                    }
                    Txt { visible: Audio.sources.length > 0; leftPadding: 12; topPadding: 14; bottomPadding: 4; font.pixelSize: Theme.small; color: Theme.main.faint; text: "Input" }
                    Repeater {
                        model: Audio.sources
                        Choice {
                            required property PwNode modelData
                            width: nodes.width
                            onHoveredChanged: nodeLens.look(this, hovered)
                            icon: "mic"
                            label: Audio.label(modelData)
                            current: Audio.source === modelData
                            onClicked: Pipewire.preferredDefaultAudioSource = modelData
                        }
                    }
                }
            }
        }
    }
}
