// VolumeService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../Config"

Singleton {
    id: root

    signal audioUpdated()

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property PwNode defaultSink: Pipewire.defaultAudioSink
    readonly property PwNodeAudio audio: defaultSink?.audio ?? null
    readonly property bool ready: defaultSink?.ready ?? false
    readonly property real maximumVolume: Settings.maximumVolume

    readonly property real volume: audio?.volume ?? 0
    readonly property bool muted: audio?.muted ?? false

    Connections {
        target: root.audio

        function onVolumeChanged() {
            if (!root.ready)
                return

            root.audioUpdated()
        }

        function onMutedChanged() {
            if (!root.ready)
                return

            root.audioUpdated()
        }
    }

    function setVolume(volume: real) {
        if (root.ready && root.audio)
            root.audio.volume = Math.max(0, Math.min(root.maximumVolume, volume))
    }

    function setMuted(muted: bool) {
        if (root.ready && root.audio)
            root.audio.muted = muted
    }

    function toggleMuted() {
        root.setMuted(!root.muted)
    }

    // Microphone: the default audio source.
    readonly property PwNode defaultSource: Pipewire.defaultAudioSource
    readonly property PwNodeAudio sourceAudio: defaultSource?.audio ?? null
    readonly property bool sourceReady: defaultSource?.ready ?? false
    readonly property real micVolume: sourceAudio?.volume ?? 0
    readonly property bool micMuted: sourceAudio?.muted ?? false

    function setMicVolume(volume: real) {
        if (root.sourceReady && root.sourceAudio)
            root.sourceAudio.volume = Math.max(0, Math.min(1, volume))
    }

    function setMicMuted(muted: bool) {
        if (root.sourceReady && root.sourceAudio)
            root.sourceAudio.muted = muted
    }

    function toggleMicMuted() {
        root.setMicMuted(!root.micMuted)
    }
}
