import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services

Scope {
    WlSessionLock {
        id: session
        locked: Lock.locked
        // Something else, such as hyprlock, already holds the screen.
        onLockedChanged: if (!locked && Lock.locked) Lock.end()
        readonly property bool ready: secure && Lock.sleepy     // it may have been locked for a while
        onReadyChanged: if (ready) nap.restart()
        WlSessionLockSurface {
            id: surface
            color: Theme.sky.paper
            LockFace {
                anchors.fill: parent
                name: surface.screen?.name ?? ""
            }
        }
    }
    Timer {
        id: nap
        interval: Theme.drift + 100     // once the fade is over, so waking shows the lock screen
        onTriggered: {
            Lock.sleepy = false;
            Ui.run(["systemctl", "suspend"]);
        }
    }
}
