import QtQuick
import qs.theme

// For things already on screen. Starts and stops gently, and keeps its speed when sent somewhere else midway.
SmoothedAnimation {
    velocity: -1
    duration: Theme.move
}
