pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: a
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool available: sink !== null && sink.audio !== null
    readonly property real volume: available ? sink.audio.volume : 0
    readonly property bool muted: available ? sink.audio.muted : true

    signal changed()

    function setVolume(v) {
        if (!available) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, v));
        changed();
    }
    function step(d) { setVolume(volume + d) }
    function toggleMute() { if (available) { sink.audio.muted = !sink.audio.muted; changed() } }

    PwObjectTracker { objects: [a.sink] }
}
