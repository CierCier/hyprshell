import QtQuick

// A clock hand from `hands.js`. It stands on the middle of its parent and points up; `rotation` sets the time.
// Painted once, at twice the size, as Shape leaves fine slanted lines ragged.
Item {
    id: hand
    property color ink
    property string outline
    readonly property int reach: 170    // room for the longest hand
    readonly property int tail: 46      // and for its other end
    readonly property int side: 34

    x: parent.width / 2
    y: parent.height / 2
    onInkChanged: picture.requestPaint()

    Canvas {
        id: picture
        x: -hand.side
        y: -hand.reach
        width: hand.side * 4
        height: (hand.reach + hand.tail) * 2
        scale: 0.5
        transformOrigin: Item.TopLeft
        smooth: true
        onPaint: {
            const g = getContext("2d");
            g.reset();
            g.scale(2, 2);
            g.translate(hand.side, hand.reach);
            g.fillStyle = hand.ink;
            g.path = hand.outline;
            g.fill();
        }
    }
}
