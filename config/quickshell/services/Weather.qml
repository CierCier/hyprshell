pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads the same cached wttr.in script the lock screen uses.
Singleton {
    id: root
    property real celsius: NaN
    readonly property string temperature: isNaN(celsius) ? "" : `${Math.round(Prefs.fahrenheit ? celsius * 1.8 + 32 : celsius)}°`
    property string icon: "cloud"

    function refresh() {
        fetch.running = true;
    }
    Connections {
        target: Prefs
        function onCityChanged() {
            fetch.fresh = true;
            fetch.running = true;
        }
    }

    Process {
        id: fetch
        property bool fresh: false      // the script keeps its last answer a while, whatever the city
        environment: ({
                WEATHER_CITY: Prefs.city ? encodeURIComponent(Prefs.city).replace(/%20/g, "+") : null,
                CACHE_TIMEOUT: fresh ? "0" : null
            })
        property string asked
        onStarted: asked = Prefs.city
        onExited: {
            fresh = asked !== Prefs.city;       // changed while it was asking
            if (fresh)
                Qt.callLater(root.refresh);
        }
        command: [`${Quickshell.env("HOME")}/.config/hypr/scripts/weather`]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = text.match(/([+-]?\d+)\s*°C/);
                root.celsius = t ? parseInt(t[1]) : NaN;
                const kinds = [[/⛈|🌩/u, "cloud-lightning"], [/🌨|❄/u, "cloud-snow"], [/🌧|🌦/u, "cloud-rain"], [/🌫/u, "cloud-fog"], [/⛅|🌤|🌥/u, "cloud-sun"], [/☀/u, "sun"]];
                root.icon = kinds.find(k => k[0].test(text))?.[1] ?? "cloud";
            }
        }
    }
}
