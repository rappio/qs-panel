pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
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

    // Apps recording from a microphone. Level meters (pavucontrol, visualisers)
    // and captures of what is playing (monitor streams) are not counted.
    // Tracked separately from `recording`: properties (needed by the filter
    // below) are only filled in for tracked nodes.
    readonly property var recordStreams: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioInStream)
    readonly property var recording: recordStreams.filter(n => {
        if (!n.audio || !n.ready)
            return false;
        const p = n.properties ?? {};
        if (p["stream.monitor"] === "true" || p["stream.capture.sink"] === "true")
            return false;
        if (/peak detect/i.test(p["media.name"] ?? ""))
            return false;
        return !/pavucontrol|cava|quickshell/i.test([p["application.name"], p["application.process.binary"]].join(" "));
    })

    // Players that expose media controls (MPRIS) and have a track loaded or playing.
    // Some apps register twice (VLC does); keep one entry per app and track.
    readonly property var players: {
        const seen = [];
        return Mpris.players.values.filter(p => {
            if (p.trackTitle === "" && !p.isPlaying)
                return false;
            const key = p.identity + "\n" + p.trackTitle;
            if (seen.includes(key))
                return false;
            seen.push(key);
            return true;
        });
    }

    // Short name. ALSA descriptions of a card with several outputs start with
    // the card's name ("... HD Audio Controller Speaker"); the nickname doesn't.
    function deviceName(node: var): string {
        if (!node)
            return "";
        if (/^alsa_output\.pci-.*speaker/i.test(node.name))
            return "Laptop speakers";
        if (/^alsa_output\.pci-.*headphone/i.test(node.name))
            return "Headphones";
        if (/^alsa_input\.pci-.*__Mic1__/i.test(node.name))
            return "Laptop microphone";
        const description = node.description ?? "";
        if (/HD Audio Controller/.test(description) && node.nickname)
            return node.nickname;
        return description.replace(/ Analog Stereo$/, "") || node.nickname || node.name;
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
        objects: [root.sink, root.source, ...root.sinks, ...root.sources, ...root.streams, ...root.recordStreams]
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
