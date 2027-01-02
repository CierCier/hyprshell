pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    // Whatever is playing, else whatever could be.
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.canControl && p.trackTitle) ?? null
    readonly property bool active: player !== null && player.trackTitle !== ""
}
