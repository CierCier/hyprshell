pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.theme

// Locks the session. modules/LockScreen.qml is what you see. Only the right password ends it:
// never add a way to unlock to the IPC.
Singleton {
    id: root
    property bool locked: false
    property bool leaving: false        // the password was right; the desktop is fading back in
    property bool sleepy: false         // suspend as soon as nothing can be seen
    property string typed: ""
    property bool checking: false
    property string trouble: ""
    property bool caps: false

    // The desktop as it was, to fade out of and back into. The files go as soon as they are locked away.
    readonly property string temp: `${Quickshell.env("XDG_RUNTIME_DIR")}/rhine-lock`
    property string stamp: ""
    function picture(screen: string): string {
        return stamp ? `file://${temp}-${stamp}-${screen}.ppm` : "";
    }

    function lock() {
        if (locked || stamp)
            return;
        const busy = Ui.panel !== "" || Shot.open;
        Ui.close();
        Shot.close();
        stamp = Date.now();
        room.interval = busy ? Theme.leave : 1;     // an open panel leaves first, or it would be there on the way back
        room.restart();
        limit.restart();
    }
    function suspend() {
        if (!Prefs.lockOnSleep) {
            Ui.run(["systemctl", "suspend"]);
            return;
        }
        sleepy = true;
        lock();
    }
    Timer {
        id: room
        onTriggered: {
            grab.command = ["sh", "-c", 'to=$1; shift; umask 077; for s; do grim -t ppm -o "$s" "$to-$s.ppm" & done; wait', "sh", `${root.temp}-${root.stamp}`, ...Quickshell.screens.map(s => s.name)];
            grab.running = true;
        }
    }
    Process {
        id: grab
        onExited: if (root.stamp) root.engage()
    }
    // No picture is no reason not to lock.
    Timer { id: limit; interval: Theme.second; onTriggered: root.engage() }
    function engage() {
        if (locked)
            return;
        limit.stop();
        room.stop();
        grab.running = false;               // a screen that is off may never answer
        typed = trouble = "";
        caps = checking = leaving = false;
        Quickshell.watchFiles = false;      // a reload would forget that the screen is locked
        locked = true;
        loaded.restart();
    }
    Timer { id: loaded; interval: 3 * Theme.second; onTriggered: root.forget() }
    function forget() {
        Ui.run(["sh", "-c", 'rm -f -- "$1"-*.ppm', "sh", temp]);
    }

    function submit() {
        if (!locked || leaving || checking || typed === "")
            return;
        trouble = "";
        checking = true;
        if (!pam.start())
            refuse("The password could not be checked");
    }
    function refuse(why: string) {
        checking = false;
        typed = "";
        trouble = why;
    }
    PamContext {
        id: pam
        config: "login"
        onPamMessage: if (responseRequired) respond(root.typed)
        onError: root.refuse("The password could not be checked")
        onCompleted: result => {
            if (!root.checking)
                return;
            if (result === PamResult.Success) {
                root.leaving = true;
                away.restart();
            } else {
                root.refuse("That password did not work");
            }
        }
    }
    // A timer, not the end of the fade: a screen that is off draws no frames.
    Timer { id: away; interval: Theme.settle + 80; onTriggered: root.end() }
    function end() {
        locked = leaving = checking = sleepy = false;
        typed = trouble = stamp = "";
        Quickshell.watchFiles = true;
    }

    // Comes back to a locked screen if the shell was restarted behind it.
    Component.onCompleted: {
        forget();
        check.running = true;
    }
    Process {
        id: check
        command: ["hyprctl", "-j", "locked"]
        stdout: StdioCollector { onStreamFinished: if (/true/.test(text)) root.engage() }
    }
}
