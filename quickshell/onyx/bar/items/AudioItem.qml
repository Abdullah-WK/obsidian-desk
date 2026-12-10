// Output level/mute icon (services/Audio picks the sink that really sets the loudness).
// Scroll ±5 %. Click toggles mute. Popout: audio.
import QtQuick
import Quickshell.Services.Pipewire
import qs
import qs.bar
import qs.bar.popouts
import qs.components
import qs.services

BarItem {
    id: root

    readonly property real volume: Audio.volume
    readonly property bool muted: Audio.muted
    readonly property string icon: muted ? "volume_off" : volume < 0.01 ? "volume_mute" : volume < 0.5 ? "volume_down" : "volume_up"

    align: "right"
    popout: AudioPopout {
        host: root.host
    }

    onActivated: Audio.toggleMute()
    onScrolled: delta => Audio.step(delta > 0 ? 0.05 : -0.05)

    Icon {
        text: root.icon
        color: root.ink
        anchors.verticalCenter: parent.verticalCenter
    }
}
