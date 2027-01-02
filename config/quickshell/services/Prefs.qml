pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every choice the shell remembers, in ~/.local/state/quickshell/by-shell/rhine/prefs.json. The defaults, and
// what each one takes, are in the adapter below. Edits to the file count at once; modules/Settings.qml is the panel.
Singleton {
    id: root
    property alias night: data.night
    property alias solid: data.solid
    property alias contours: data.contours
    property alias corners: data.corners
    property alias pace: data.pace
    property alias warmth: data.warmth
    property alias wallpaper: data.wallpaper
    property alias wallpaperFolder: data.wallpaperFolder

    property alias bar: data.bar
    property alias barLyrics: data.barLyrics
    property alias scrollStep: data.scrollStep
    property alias levelSeconds: data.levelSeconds
    property alias lyrics: data.lyrics

    property alias clock24: data.clock24
    property alias weekStart: data.weekStart
    property alias fahrenheit: data.fahrenheit
    property alias city: data.city

    property alias lockAfter: data.lockAfter
    property alias darkAfter: data.darkAfter
    property alias suspendAfter: data.suspendAfter
    property alias lockOnSleep: data.lockOnSleep
    property alias lockMusic: data.lockMusic
    property alias lockCount: data.lockCount
    property alias countdown: data.countdown

    property alias dnd: data.dnd
    property alias toastSeconds: data.toastSeconds
    property alias toastCount: data.toastCount

    property alias recordSound: data.recordSound
    property alias captureFolder: data.captureFolder
    property alias clipKeep: data.clipKeep
    property alias clipRead: data.clipRead

    property alias usage: data.usage

    function countLaunch(id: string) {
        const next = Object.assign({}, data.usage);
        next[id] = (next[id] ?? 0) + 1;
        data.usage = next;
    }

    FileView {
        id: file
        path: Quickshell.statePath("prefs.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                noctalia.path = `${Quickshell.env("HOME")}/.local/state/noctalia/usage_counts.json`;
        }

        JsonAdapter {
            id: data
            property bool night: false              // night colours
            property bool solid: false              // solid panels, not glass
            property bool contours: true            // contour lines on panels
            property real corners: 1                // 0.5 tight, 1 soft, 1.3 round
            property real pace: 1                   // how long motion takes: 0 none, 0.7 quick, 1 normal, 1.5 slow
            property int warmth: 4200               // night light, in kelvin
            property string wallpaper: ""           // a file; empty for the painted sky
            property string wallpaperFolder: ""     // empty for ~/Pictures/Wallpapers

            property string bar: "aside"            // always | aside (for windows) | touch (only at the top edge)
            property bool barLyrics: true           // the line being sung, not the title
            property int scrollStep: 2              // percent per notch, over the bar
            property real levelSeconds: 1.5         // how long the volume and brightness show
            property bool lyrics: true              // look lyrics up online

            property bool clock24: true
            property int weekStart: 1               // 0 Sunday, 1 Monday, 6 Saturday
            property bool fahrenheit: false
            property string city: ""                // for the weather; empty goes by your internet address

            property int lockAfter: 5               // idle minutes; 0 is never, here and below
            property int darkAfter: 10              // idle minutes until the screen turns off
            property int suspendAfter: 0            // idle minutes until the computer sleeps
            property bool lockOnSleep: true         // for Suspend on the power screen
            property bool lockMusic: true           // song and lyrics on the lock screen
            property bool lockCount: true           // how many notifications wait, on the lock screen
            property int countdown: 5               // seconds to change your mind on the power screen

            property bool dnd: false                // do not disturb
            property int toastSeconds: 5
            property int toastCount: 4              // on screen at once

            property bool recordSound: false        // record the computer's sound
            property string captureFolder: ""       // empty for ~/Pictures/Screenshots
            property int clipKeep: 20000            // clipboard entries; applied when the shell starts
            property bool clipRead: true            // find the words in copied images

            property var usage: ({})                // how often each app was opened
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
