pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    readonly property Tone main: Tone { night: Prefs.night }
    // The bar sits straight on the wallpaper, so it follows the sky behind it.
    readonly property Tone bar: Tone { night: Prefs.night || Wall.darkTop }

    readonly property string sans: "IBM Plex Sans"
    readonly property string serif: "Bodoni Moda"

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
