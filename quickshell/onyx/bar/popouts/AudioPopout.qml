pragma ComponentBehavior: Bound
// audio · NN%: slider, sink rows (selected = default), mic row with mute state.
import QtQuick
import Quickshell.Services.Pipewire
import qs
import qs.components
import qs.services

Column {
    id: root

    required property var host

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property real volume: Audio.volume

    width: 240
    spacing: 10

    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks]
    }

    function setVolume(v: real): void {
        Audio.setVolume(v);
    }

    function sinkName(n: PwNode): string {
        // nickname is the short, user-facing name ("Speakers", "HDMI 2"); description is the long chipset string
        const name = n.nickname || n.description || n.name;
        return name.replace(/^Family 17h\/19h\/1ah |^700 Series Chipset Family /, "").replace(" Output", "");
    }

    function sinkIcon(n: PwNode): string {
        const s = (n.description + " " + n.name).toLowerCase();
        if (s.includes("headphone") || s.includes("headset") || s.includes("bluez"))
            return "headphones";
        if (s.includes("hdmi") || s.includes("display"))
            return "tv";
        return "speaker";
    }

    PopoutHeader {
        label: "audio"
        value: Audio.muted ? "muted" : Math.round(Audio.volume * 100) + "%"
        showSwitch: Audio.available
        checked: !Audio.muted
        onToggled: Audio.toggleMute()
    }

    Slider {
        width: parent.width
        value: root.volume
        onMoved: v => root.setVolume(v)
    }

    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: root.sinks
            PopRow {
                required property PwNode modelData
                icon: root.sinkIcon(modelData)
                text: root.sinkName(modelData)
                selected: modelData === root.sink
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
        PopRow {
            visible: root.source !== null
            icon: root.source?.audio?.muted ? "mic_off" : "mic"
            text: root.source ? root.sinkName(root.source) : "Mic"
            trailing: root.source?.audio?.muted ? "muted" : Math.round((root.source?.audio?.volume ?? 0) * 100) + "%"
            onClicked: if (root.source?.audio) root.source.audio.muted = !root.source.audio.muted
        }
    }

    PopCta {
        text: "scroll the bar icon · volume ±5%"
    }
}
