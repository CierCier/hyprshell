pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string sky: `${Quickshell.shellDir}/art/sky.jpg`
    readonly property string path: Prefs.wallpaper || sky
    readonly property string folder: Prefs.wallpaperFolder || `${Quickshell.env("HOME")}/Pictures/Wallpapers`
    property var files: []

    // Luminance of the strip the bar sits on.
    readonly property bool darkTop: {
        const c = quantizer.colors[0];
        return c ? (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) < 0.5 : true;
    }

    function set(file: string) {
        Prefs.wallpaper = file === sky ? "" : file;
    }
    function scan() {
        finder.running = true;
    }

    ColorQuantizer {
        id: quantizer
        source: `file://${root.path}`
        depth: 0
        rescaleSize: 64
        // In the picture's own pixels; a rectangle larger than the picture is ignored.
        imageRect: Qt.rect(0, 0, 1000, 100)
    }

    Process {
        id: finder
        command: ["find", "-L", root.folder, "-type", "f", "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector {
            onStreamFinished: root.files = [root.sky].concat(text.trim().split("\n").filter(f => f).sort())
        }
    }
}
