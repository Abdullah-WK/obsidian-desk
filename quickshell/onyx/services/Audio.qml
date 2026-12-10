pragma Singleton
// The output that actually sets how loud things are.
//
// Normally that is the default sink. With EasyEffects running, the default sink is its virtual
// "Easy Effects Sink", and EasyEffects taps that sink before its volume and mute are applied
// (monitor.channel-volumes = false, measured 2026-12-10: 94 % → 15 % changed nothing at the
// speakers). So in that case the controls follow the link out of EasyEffects' last stage
// (ee_soe_output_level) to the hardware sink it plays into, and act on that one instead.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode defaultSink: Pipewire.defaultAudioSink
    readonly property bool viaEffects: defaultSink?.name === "easyeffects_sink"
    readonly property PwNode effectsOut: viaEffects ? (Pipewire.nodes.values.find(n => n.name === "ee_soe_output_level") ?? null) : null
    readonly property PwNode effectsTarget: {
        for (const g of links.linkGroups) {
            if (g.target?.isSink && !g.target.isStream && g.target.audio)
                return g.target;
        }
        return null;
    }
    // the sink to read and control
    readonly property PwNode sink: effectsTarget ?? defaultSink

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool available: !!sink?.audio

    PwNodeLinkTracker {
        id: links
        node: root.effectsOut
    }
    PwObjectTracker {
        objects: [root.sink, root.defaultSink]
    }

    function setVolume(v: real): void {
        if (!sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    function step(delta: real): void {
        setVolume(volume + delta);
    }

    // unmuting a sink that sits at zero would stay silent (and look the same): bring it back at 30 %
    function toggleMute(): void {
        if (!sink?.audio)
            return;
        if (sink.audio.muted) {
            sink.audio.muted = false;
            if (sink.audio.volume < 0.02)
                sink.audio.volume = 0.3;
        } else {
            sink.audio.muted = true;
        }
    }
}
