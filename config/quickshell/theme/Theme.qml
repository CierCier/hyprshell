pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    readonly property Tone main: Tone { night: Prefs.night; solid: Prefs.solid }
    // The bar sits straight on the wallpaper, so it follows the sky behind it.
    readonly property Tone bar: Tone { night: Prefs.night || Wall.darkTop; solid: Prefs.solid }

    readonly property string sans: "IBM Plex Sans"
    readonly property string serif: "Bodoni Moda"
    readonly property int tiny: 11
    readonly property int small: 12
    readonly property int text: 13
    readonly property int strong: 14
    readonly property int large: 15
    readonly property int lead: 17
    readonly property int title: 22
    readonly property int figure: 19    // numbers in a row: the bar's clock, levels
    readonly property int verse: 24     // a line of lyrics on the lock screen
    readonly property int display: 36
    readonly property int answer: 64    // the launcher's sums
    readonly property int clock: 84
    readonly property int letter: 400   // the one behind the launcher's grid

    // Corners, from the smallest thing that has them to a whole panel.
    readonly property real chip: 10 * Prefs.corners
    readonly property real row: 12 * Prefs.corners
    readonly property real control: 14 * Prefs.corners
    readonly property real tile: 16 * Prefs.corners
    readonly property real card: 20 * Prefs.corners
    readonly property int lift: 9       // how far the shadow of a lens reaches past its edge

    // How long things take, in milliseconds. `Prefs.pace` stretches them all; 0 is no motion.
    // A timer that waits for one of these must use it too, never a number of its own.
    readonly property real pace: Prefs.pace
    readonly property int step: 22 * pace       // between one arrival and the next
    readonly property int touch: 130 * pace     // answers a press
    readonly property int quick: 180 * pace     // answers the pointer
    readonly property int fade: 250 * pace      // comes or goes in place
    readonly property int move: 360 * pace      // travels a short way
    readonly property int settle: 420 * pace    // rearranges
    readonly property int drift: 700 * pace     // the sky, and large panels
    readonly property int long: 900 * pace      // drawn once, to be watched
    readonly property int leave: 260            // Hyprland taking a surface away: fadeLayersOut in animations.lua, and a little over

    // How long to wait. These are about people and programs, so `pace` leaves them alone.
    readonly property int second: 1000
    readonly property int still: 120            // typing, pointing or a run of events has stopped
    readonly property int linger: 350           // a slip of the pointer is over
    readonly property int read: 2500            // left alone long enough to go back

    // Colours that stay the same by day and night: the painted sky, and what capture draws with.
    readonly property QtObject sky: QtObject {
        readonly property color ink: "#3d4763"
        readonly property color blue: "#5b70b8"
        readonly property color ghost: "#a9bac4"
        readonly property color star: "#b6c1da"
        readonly property color paper: "#f6f8fc"
        readonly property color chart: Qt.rgba(0.08, 0.12, 0.31, 0.4)
        readonly property color shade: Qt.rgba(0.02, 0.03, 0.08, 0.18)
        readonly property color moonLit: "#eef1f7"
        readonly property color moonDark: "#4b5673"
        readonly property color moonSea: "#b4c0da"
    }
    readonly property list<color> pens: ["#6f86d6", "#c4606f", "#d9a35e", "#5f9c86", "#2b3450", "#f2f4f9"]
    readonly property var scenes: ({
            sky: ["#5f6b8c", "#dbe1ee"],
            dusk: ["#39425f", "#9aa7cb"],
            dawn: ["#cdd6ec", "#f0dde0"],
            paper: ["#eceff6", "#dfe4ee"],
            clear: ["transparent", "transparent"]
        })

    // Where an item starts on its window, whatever moves it for show. Glass draws its content as a picture,
    // so it has to start on a whole pixel of the screen or all of it blurs at a scale like 1.2.
    function start(item: Item): point {
        let x = 0, y = 0;
        for (let i = item; i; i = i.parent) {
            x += i.x + (i.nudge?.x ?? 0);
            y += i.y + (i.nudge?.y ?? 0);
        }
        return Qt.point(x, y);
    }

    readonly property int barHeight: 32
    readonly property int barTop: 6
    function barWidth(screenWidth: real): real {
        return Math.max(Math.min(screenWidth, 900), screenWidth - 480);
    }

    // For things arriving, which fade in over a few pixels. What is already on screen moves with Glide.
    readonly property int ease: Easing.OutCubic
    readonly property int near: 150     // the furthest anything travels; beyond it, fade out here and in there
}
