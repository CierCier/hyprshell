import QtQuick
import qs.theme

Text {
    property Tone pal: Theme.main
    color: pal.ink
    font.family: Theme.sans
    font.pixelSize: Theme.text
    elide: Text.ElideRight
    textFormat: Text.PlainText
}
