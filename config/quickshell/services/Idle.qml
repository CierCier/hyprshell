pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// Locks and turns the screen off when nobody is there. Playing video and "Stay awake" hold both off.
Singleton {
    id: root
    readonly property int minute: 60
    readonly property bool dark: away.idle || behind.idle
    property bool asleep: false     // dark since the last key or pointer move; that first key only wakes the screen

    function watch() {}             // `shell.qml` calls this, as a singleton starts when it is first used

    // One monitor for each time, made anew when the setting changes: Quickshell 0.3.2 stops hearing from a
    // monitor whose timeout changes while it is on.
    component Watch: Variants {
        id: watch
        property int after: 0       // minutes; 0 is never
        property bool holds: true   // video and "Stay awake" count
        readonly property bool idle: instances.some(m => m.isIdle)
        model: after > 0 ? [after] : []
        IdleMonitor {
            required property int modelData
            timeout: modelData * root.minute
            respectInhibitors: watch.holds
        }
    }
    Watch {
        after: Lock.locked ? 0 : Prefs.lockAfter
        onIdleChanged: if (idle) Lock.lock()
    }
    Watch {
        id: away
        after: Prefs.darkAfter
    }
    // Nobody is watching a locked screen, so it goes sooner and nothing holds it.
    Watch {
        id: behind
        after: Lock.locked ? Prefs.darkLocked : 0
        holds: false
    }
    onDarkChanged: {
        if (dark)
            asleep = true;
        light(!dark);
    }
    function light(on: bool) {
        const state = on ? "on" : "off";
        Ui.dispatch(`hl.dsp.dpms({ action = "${state}" })`, `dpms ${state}`);
    }
    Component.onDestruction: if (dark) light(true)
}
