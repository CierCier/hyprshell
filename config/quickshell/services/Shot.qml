pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// Screenshots and recordings. The screen is frozen with grim first, then modules/Capture.qml works on the picture.
Singleton {
    id: root
    property string mode: "area"    // area: choose, then edit | copy | text: done on release | edit: an existing picture
    property string file: ""        // the picture being worked on
    readonly property bool loose: mode === "edit"
    readonly property string temp: `${Quickshell.env("XDG_RUNTIME_DIR")}/rhine-capture`
    readonly property string folder: Prefs.captureFolder || Quickshell.env("XDG_SCREENSHOTS_DIR") || `${Quickshell.env("HOME")}/Pictures/Screenshots`
    property bool open: false       // modules/CaptureStage.qml is up
    property ShellScreen screen: null
    function close() {
        open = false;
    }

    // Frozen screens and finished pictures wait here only as long as something needs them.
    function discard(path: string) {
        if (path.startsWith(temp))
            Ui.run(["rm", "-f", "--", path]);
    }
    Component.onCompleted: Ui.run(["sh", "-c", 'rm -f -- "$1"-*.png', "sh", temp])     // left by a crash

    function stamp(): string {
        return `${folder}/${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")}`;
    }
    function take(how: string) {
        if (recording || roll.running) {
            stopRecording();
            return;
        }
        if (grab.running || wait.running || open)
            return;
        // An earlier "Copied" does not belong in the picture.
        const stale = Notifs.toasts.filter(n => n.appName === "Capture");
        stale.forEach(n => Notifs.hide(n));
        wait.interval = stale.length ? Theme.leave : 1;
        mode = how;
        screen = Ui.screen;
        const next = `${temp}-${Date.now()}.png`;
        grab.target = next;
        grab.command = how === "screen" ? ["grim", next] : ["grim", "-l", "1", "-o", screen.name, next];
        wait.restart();
    }
    // Lets that notice leave. Open panels and menus stay, and are in the picture.
    Timer {
        id: wait
        onTriggered: grab.running = true
    }
    Process {
        id: grab
        property string target
        onExited: code => {
            if (code !== 0) {
                Ui.run(["notify-send", "-a", "Capture", "Could not read the screen"]);
            } else if (root.mode === "screen") {
                root.deliver(target, true, true);
            } else {
                root.file = target;
                root.open = true;
            }
        }
    }
    function edit(path: string) {
        mode = "edit";
        file = path;
        screen = Ui.screen;
        Ui.close();
        open = true;
    }

    // Copies and saves a finished picture, and says so. The notice can open it again.
    function deliver(path: string, copy: bool, save: bool) {
        Ui.launch(["sh", "-c", `
            file=$1 said= bad=
            if [ "$2" = 1 ]; then wl-copy --type image/png < "$1" && said=Copied || bad="Could not copy"; fi
            if [ "$3" = 1 ]; then
                to=$4 n=2
                while [ -e "$to.png" ]; do to=$4-$n n=$((n + 1)); done
                if mkdir -p -- "$(dirname -- "$4")" && cp -- "$1" "$to.png"; then
                    file=$to.png said=\${said:+Copied and saved} said=\${said:-Saved}
                else
                    bad="\${bad:+$bad. }Could not save"
                fi
            fi
            did=$(notify-send -e -a Capture -i "$file" -A edit=Edit -A open=Open "\${bad:-$said}" "$([ "$file" = "$1" ] || basename -- "$file")")
            case $did in
                edit) "$5" edit "$file"; [ "$file" = "$1" ] || rm -f -- "$1" ;;
                open) xdg-open "$file"; [ "$file" = "$1" ] || rm -f -- "$1" ;;
                *) rm -f -- "$1" ;;
            esac
        `, "sh", path, copy ? "1" : "0", save ? "1" : "0", stamp(), `${Quickshell.env("HOME")}/.local/bin/rhine`]);
    }
    function read(path: string) {
        reader.command = ["sh", "-c", 'ocr-daemon --request "$1" || indra-ocr "$1" --format text --mode ocr --cores 4; rm -f -- "$1"', "sh", path];
        reader.running = true;
    }
    Process {
        id: reader
        stdout: StdioCollector {
            onStreamFinished: {
                const words = text.trim();
                if (words)
                    Quickshell.clipboardText = words;
                Ui.run(["notify-send", "-e", "-a", "Capture", words ? "Text copied" : "No text found", words.slice(0, 200)]);
            }
        }
    }

    property alias recording: recorder.running
    property bool clear: false      // the bar is not in the recording, so it can stay up and show the stop button
    readonly property bool showing: recording && clear
    property string film
    function record(x: real, y: real, w: real, h: real) {
        film = stamp() + ".mp4";
        // Even sizes only: the video format needs them.
        const area = `${Math.round(x)},${Math.round(y)} ${Math.round(w / 2) * 2}x${Math.round(h / 2) * 2}`;
        const sound = Prefs.recordSound && Audio.sink ? [`--audio=${Audio.sink.name}.monitor`] : [];
        recorder.command = ["sh", "-c", 'mkdir -p -- "$(dirname -- "$1")"; out=$1; shift; exec wf-recorder "$@" -f "$out"', "sh", film, "-g", area, "-p", "preset=veryfast", "-x", "yuv420p", ...sound];
        clear = y - screen.y > Theme.barTop + Theme.barHeight || h < 1;
        roll.restart();
    }
    // Once the capture surface is off the screen, or it would be in the first frames.
    Timer { id: roll; interval: Theme.leave; onTriggered: recorder.running = true }
    function stopRecording() {
        roll.stop();
        recorder.signal(2);     // wf-recorder finishes the file on interrupt
    }
    Process {
        id: recorder
        onExited: code => Ui.launch(["sh", "-c", `
            [ -s "$1" ] || exec notify-send -e -a Capture "Recording failed"
            did=$(notify-send -e -a Capture -A open=Play -A show=Folder "Recording saved" "$(basename -- "$1")")
            case $did in open) exec xdg-open "$1";; show) exec xdg-open "$(dirname -- "$1")";; esac
        `, "sh", root.film])
    }
}
