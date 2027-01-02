pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root
    readonly property WifiDevice wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property var current: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property string icon: wired ? "ethernet-port" : current ? bars(current.signalStrength) : "wifi-off"

    function bars(strength: real): string {
        return strength > 0.6 ? "wifi" : strength > 0.3 ? "wifi-high" : "wifi-low";
    }
}
