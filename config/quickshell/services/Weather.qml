pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads the same cached wttr.in script the lock screen uses.
Singleton {
    id: root
    property string temperature: ""
    property string icon: "cloud"

    function refresh() {
        fetch.running = true;
    }

    Process {
        id: fetch
        command: [`${Quickshell.env("HOME")}/.config/hypr/scripts/weather`]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.match(/([+-]?\d+)\s*°C/);
                root.temperature = t ? `${parseInt(t[1])}°` : "";
                const kinds = [[/⛈|🌩/u, "cloud-lightning"], [/🌨|❄/u, "cloud-snow"], [/🌧|🌦/u, "cloud-rain"], [/🌫/u, "cloud-fog"], [/⛅|🌤|🌥/u, "cloud-sun"], [/☀/u, "sun"]];
                root.icon = kinds.find(k => k[0].test(text))?.[1] ?? "cloud";
            }
        }
    }
}
