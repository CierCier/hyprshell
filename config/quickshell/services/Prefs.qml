pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the shell remembers, in ~/.local/state/quickshell/by-shell/rhine/prefs.json.
Singleton {
    id: root
    property alias night: data.night
    property alias dnd: data.dnd
    property alias wallpaper: data.wallpaper
    property alias usage: data.usage
    property alias lyrics: data.lyrics          // look lyrics up online
    property alias recordSound: data.recordSound

    function countLaunch(id: string) {
        const next = Object.assign({}, data.usage);
        next[id] = (next[id] ?? 0) + 1;
        data.usage = next;
    }

    FileView {
        id: file
        path: Quickshell.statePath("prefs.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                noctalia.path = `${Quickshell.env("HOME")}/.local/state/noctalia/usage_counts.json`;
        }

        JsonAdapter {
            id: data
            property bool night: false
            property bool dnd: false
            property string wallpaper: ""
            property var usage: ({})
            property bool lyrics: true
            property bool recordSound: false
        }
    }

    // First run only: keep the launcher order Noctalia has already learned.
    FileView {
        id: noctalia
        printErrors: false
        onLoaded: {
            try {
                const apps = JSON.parse(text()).Applications ?? {};
                const seeded = {};
                for (const path in apps)
                    seeded[path.split("/").pop().replace(/\.desktop$/, "")] = apps[path];
                data.usage = Object.assign(seeded, data.usage);
            } catch (e) {
                console.warn("could not read Noctalia's launch counts:", e);
            }
        }
    }
}
