import QtQuick
import qs.theme

Text {
    property Tone pal: Theme.main
    color: pal.ink
    font.family: Theme.sans
    font.pixelSize: 13
    elide: Text.ElideRight
    textFormat: Text.PlainText
}
