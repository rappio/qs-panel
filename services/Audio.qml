pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default output/input device state. `outputChanged` / `inputChanged` fire
// only for real volume or mute changes, not for the initial property sync
// after startup or after the default device is swapped.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    // Hardware devices and app playback streams.
    readonly property var sinks: Pipewire.nodes.values.filter(n => !n.isStream && n.isSink && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isStream && !n.isSink && n.audio)
    // Playback streams. Note `isSink` is true for these as well (it describes
    // the stream's direction, same as for output devices), so match on type.
    readonly property var streams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream && n.audio)

    function deviceName(node: var): string {
        return node.description || node.nickname || node.name;
    }

    function streamName(node: var): string {
        const p = node.properties ?? {};
        const app = p["application.name"] || node.description || node.name;
        const media = p["media.name"] ?? "";
        return media !== "" && media !== app ? app + " · " + media : app;
    }

    function setDefaultSink(node: var): void {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultSource(node: var): void {
        Pipewire.preferredDefaultAudioSource = node;
    }

    signal outputChanged
    signal inputChanged

    property bool _armed: false

    // Deferred: the change signals fire before the bindings above re-evaluate,
    // so listeners reading `volume`/`muted` synchronously would see old values.
    function _notify(sig: var): void {
        if (_armed)
            Qt.callLater(sig);
    }

    function _disarm(): void {
        _armed = false;
        arm.restart();
    }

    onSinkChanged: _disarm()
    onSourceChanged: _disarm()

    Timer {
        id: arm
        interval: 600
        running: true
        onTriggered: root._armed = true
    }

    // Node properties are only populated while the node is tracked.
    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.sources, ...root.streams]
    }

    Connections {
        target: root.sink?.audio ?? null

        function onVolumesChanged() {
            root._notify(root.outputChanged);
        }
        function onMutedChanged() {
            root._notify(root.outputChanged);
        }
    }

    Connections {
        target: root.source?.audio ?? null

        function onVolumesChanged() {
            root._notify(root.inputChanged);
        }
        function onMutedChanged() {
            root._notify(root.inputChanged);
        }
    }
}
