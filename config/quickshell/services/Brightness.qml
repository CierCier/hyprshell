pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string device: ""
    readonly property bool available: device !== "" && max > 0
    readonly property real max: parseInt(maxFile.text()) || 0
    readonly property real value: max > 0 ? (parseInt(nowFile.text()) || 0) / max : 0

    function set(v: real) {
        Quickshell.execDetached(["brightnessctl", "-q", "-d", device, "set", `${Math.round(Math.max(0.01, Math.min(1, v)) * 100)}%`]);
    }

    Process {
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.device = text.trim()
        }
    }
    FileView {
        id: maxFile
        path: root.device ? `/sys/class/backlight/${root.device}/max_brightness` : ""
        blockLoading: true
    }
    FileView {
        id: nowFile
        path: root.device ? `/sys/class/backlight/${root.device}/brightness` : ""
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
}
