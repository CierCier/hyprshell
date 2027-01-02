pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// Night light, stay-awake, the ASUS power profile, and the fan and temperature readout.
Singleton {
    id: root
    property bool watching: false      // true while the controls panel is open
    property bool awake: false
    property alias warm: sunset.running
    property string profile: ""
    property list<string> profiles: []
    property list<int> fans: []
    property int temperature: 0

    function nextProfile() {
        if (profiles.length === 0)
            return;
        const next = profiles[(profiles.indexOf(profile) + 1) % profiles.length];
        setter.command = ["asusctl", "profile", "set", next === "low-power" ? "LowPower" : next[0].toUpperCase() + next.slice(1)];
        setter.running = true;
    }

    Process {
        id: sunset
        command: ["hyprsunset", "-t", Prefs.warmth]
    }
    Connections {
        target: Prefs
        function onWarmthChanged() {
            if (root.warm)
                Ui.run(["hyprctl", "hyprsunset", "temperature", Prefs.warmth]);
        }
    }
    Process {
        id: setter
        onExited: (code, status) => {
            if (code !== 0)
                console.warn("asusctl could not set the profile, exit code", code);
            reader.running = true;
        }
    }
    Process {
        id: reader
        command: ["sh", "-c", `
            cat /sys/firmware/acpi/platform_profile 2>/dev/null || echo
            cat /sys/firmware/acpi/platform_profile_choices 2>/dev/null || echo
            for d in /sys/class/hwmon/*; do
                case $(cat $d/name) in
                    asus) cat $d/fan*_input 2>/dev/null | paste -sd' ' ;;
                    coretemp|k10temp) echo "temp $(cat $d/temp1_input)" ;;
                esac
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                root.profile = lines[0].trim();
                root.profiles = lines[1].trim().split(" ").filter(p => p);
                for (const line of lines.slice(2)) {
                    if (line.startsWith("temp "))
                        root.temperature = Math.round(parseInt(line.slice(5)) / 1000);
                    else if (line.trim())
                        root.fans = line.trim().split(" ").map(Number);
                }
            }
        }
    }
    Timer {
        running: root.watching
        interval: 3 * Theme.second
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }
}
