import QtQuick
import qs.theme

// One lens that moves between controls to whichever is being looked at, and fades when none is.
// It glides to a neighbour. Anything further away it fades out of and into, rather than fly there.
Lens {
    id: root
    property Item target: null
    property Item resting: null     // where it goes when nothing is under the pointer
    property Item shown: null
    property real inset: 0
    readonly property Item goal: target ?? resting
    readonly property rect place: shown ? spot(shown) : last
    property rect last              // stays put if the control under it goes away
    onPlaceChanged: last = place
    readonly property bool gliding: opacity > 0.05
    property bool hopping: false

    function spot(item: Item): rect {
        if (!item || !parent)
            return Qt.rect(0, 0, 0, 0);
        // mapToItem is not reactive, so touch what it depends on.
        const at = item.parent === parent ? Qt.point(item.x, item.y) : ([item.x, item.y, item.parent?.x, item.parent?.y], item.mapToItem(parent, 0, 0));
        return Qt.rect(at.x + inset, at.y + inset, item.width - inset * 2, item.height - inset * 2);
    }
    function look(item: Item, on: bool) {
        if (on)
            target = item;
        else if (target === item)
            target = null;
    }
    function follow() {
        if (!goal)
            return;
        const to = spot(goal);
        if (gliding && Theme.pace > 0 && Math.hypot(to.x + to.width / 2 - x - width / 2, to.y + to.height / 2 - y - height / 2) > Theme.near) {
            last = Qt.rect(x, y, width, height);    // fades where it is
            shown = null;
            hopping = true;
        } else if (!hopping)
            shown = goal;
    }
    onGoalChanged: follow()
    Component.onCompleted: follow()
    onOpacityChanged: {
        if (opacity > 0 || !hopping)
            return;
        if (goal)
            shown = goal;
        hopping = false;
    }

    x: place.x
    y: place.y
    width: place.width
    height: place.height
    pointer: Qt.point(-999, -999)    // rows are wide, so no spot of light in the middle
    opacity: goal && !hopping ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    Behavior on x { enabled: root.gliding; Glide {} }
    Behavior on y { enabled: root.gliding; Glide {} }
    Behavior on width { enabled: root.gliding; Glide {} }
    Behavior on height { enabled: root.gliding; Glide {} }
}
