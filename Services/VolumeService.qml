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

    // Audio outputs, for choosing where sound plays. Kept as node ids, not
    // nodes: an output disappears when its device disconnects (Bluetooth),
    // and a list model holding a deleted object crashes Quickshell.
    readonly property var outputNodes: Pipewire.nodes.values
        .filter(node => node.isSink && !node.isStream && node.audio)
    readonly property var outputIds: outputNodes
        .slice()
        .sort((a, b) => root.outputKindOrder(a) - root.outputKindOrder(b)
            || root.outputName(a).localeCompare(root.outputName(b)))
        .map(node => node.id)

    PwObjectTracker {
        objects: root.outputNodes
    }

    function outputFor(id: int): var {
        return root.outputNodes.find(node => node.id === id) ?? null
    }

    // "bluetooth", "hdmi", "usb", or "builtin".
    function outputKind(node: var): string {
        const name = node?.name ?? ""
        const api = node?.properties?.["device.api"] ?? ""
        if (api === "bluez5" || name.startsWith("bluez_"))
            return "bluetooth"
        if (/hdmi|displayport/i.test(name))
            return "hdmi"
        if ((node?.properties?.["device.bus"] ?? "") === "usb" || name.includes(".usb-"))
            return "usb"
        return "builtin"
    }

    function outputKindOrder(node: var): int {
        return ["builtin", "bluetooth", "usb", "hdmi"].indexOf(root.outputKind(node))
    }

    // A short name: the device for Bluetooth and USB, the monitor for HDMI,
    // and "Built-in audio" for the laptop's own card.
    function outputName(node: var): string {
        if (!node)
            return ""
        switch (root.outputKind(node)) {
        case "builtin":
            return "Built-in audio"
        case "hdmi": {
            const monitor = (node.description ?? "").match(/\[([^\]]+)\]\s*$/)
            return monitor ? monitor[1] : (node.nickname || "HDMI")
        }
        default:
            return node.description || node.nickname || node.name
        }
    }

    function outputDetail(node: var): string {
        switch (root.outputKind(node)) {
        case "bluetooth": return "Bluetooth"
        case "hdmi": return "HDMI"
        case "usb": return "USB"
        default: return "Speakers or headphone jack"
        }
    }

    function outputIcon(node: var): string {
        switch (root.outputKind(node)) {
        case "bluetooth": return "headphones"
        case "hdmi": return "monitor"
        default: return "speaker"
        }
    }

    function setOutput(id: int): void {
        const node = root.outputFor(id)
        if (node)
            Pipewire.preferredDefaultAudioSink = node
    }

    function selectOutputOffset(offset: int): void {
        const ids = root.outputIds
        if (ids.length < 2)
            return
        const index = ids.indexOf(root.defaultSink?.id ?? -1)
        root.setOutput(ids[(index + offset + ids.length) % ids.length])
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
