import QtQuick
import qs.theme
import qs.services

// One line of lyrics. When the source times each word, the blue follows the voice through it.
Item {
    id: root
    required property var line
    property bool here: false
    readonly property bool timed: line.words.length > 0
    property real size: 24
    implicitHeight: timed ? flow.implicitHeight : whole.implicitHeight

    Txt {
        id: whole
        visible: !root.timed
        width: parent.width
        wrapMode: Text.Wrap
        elide: Text.ElideNone
        font.pixelSize: root.size
        font.weight: Font.DemiBold
        color: root.here && Lyrics.synced ? Theme.main.blue : Theme.main.ink
        Behavior on color { ColorAnimation { duration: Theme.fade } }
        text: root.line.text || "· · ·"
    }
    Flow {
        id: flow
        visible: root.timed
        width: parent.width
        Repeater {
            model: root.timed ? root.line.words : []
            Item {
                id: word
                required property var modelData
                readonly property real done: root.here ? Math.max(0, Math.min(1, (Lyrics.now - modelData.t) / Math.max(0.05, modelData.end - modelData.t))) : 0
                width: under.implicitWidth
                height: under.implicitHeight
                Txt {
                    id: under
                    font.pixelSize: root.size
                    font.weight: Font.DemiBold
                    text: word.modelData.text
                }
                Item {
                    width: parent.width * word.done
                    height: parent.height
                    clip: true
                    Txt {
                        font: under.font
                        elide: Text.ElideNone
                        color: Theme.main.blue
                        text: word.modelData.text
                    }
                }
            }
        }
    }
}
