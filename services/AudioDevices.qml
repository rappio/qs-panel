pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.config

// Headphones being connected and disconnected: Bluetooth, and the 3.5 mm jack
// of the built-in card. Changes are compared once things have settled, so one
// event gives one `changed()`, after the default device has been switched.
//
// - Bluetooth headphones count as gone only when the Bluetooth device itself
//   disconnects. Switching to the headset profile for a call recreates their
//   output, and a PipeWire restart removes it for a moment.
// - The jack is read from the built-in card's outputs: a Headphones output
//   exists only while something is plugged in. While the card has neither
//   Speaker nor Headphones (resume, startup) the last known state is kept.
Singleton {
    id: root

    // The last event, for the OSD.
    property string deviceId: "" // "jack" or a Bluetooth address
    property string deviceName: ""
    property bool connected: false
    property bool micChanged: false
    readonly property bool isDefault: deviceId !== "" && _defaultId === deviceId
    // 0..1, or -1 when unknown.
    readonly property real battery: {
        const d = Bluetooth.devices.values.find(d => d.address === deviceId);
        return connected && d?.batteryAvailable ? d.battery : -1;
    }

    // True from the first sign of a change until it has been handled.
    readonly property bool settling: settle.running

    signal changed

    // Current headphones: { id: name }. `null` jack state means unknown.
    readonly property var _jack: {
        const names = Audio.sinks.map(n => n.name).filter(n => /^alsa_output\.pci-/.test(n));
        if (names.some(n => /headphone/i.test(n)))
            return true;
        return names.some(n => /speaker/i.test(n)) ? false : null;
    }
    readonly property var _btOutputs: Audio.sinks.map(n => _btAddress(n.name)).filter(a => a !== "")
    readonly property var _btConnected: Bluetooth.devices.values.filter(d => d.connected).map(d => d.address)
    readonly property string _defaultId: {
        const name = Audio.sink?.name ?? "";
        return _btAddress(name) || (/^alsa_output\.pci-.*headphone/i.test(name) ? "jack" : "");
    }

    readonly property string _signature: JSON.stringify([_jack, _btOutputs, _btConnected, _defaultId, Audio.source?.name ?? ""])

    // State at the last settled moment.
    property var _known: ({})
    property string _knownDefault: ""
    property string _knownSource: ""
    property bool _jackKnown: false
    property bool _started: false
    property bool _paused: false

    // bluez_output.AA_BB_CC_DD_EE_FF.1 -> AA:BB:CC:DD:EE:FF
    function _btAddress(node: string): string {
        const m = node.match(/^bluez_output\.([0-9A-F]{2}(?:[_:][0-9A-F]{2}){5})/i);
        return m ? m[1].replace(/_/g, ":").toUpperCase() : "";
    }

    function _btName(address: string): string {
        const d = Bluetooth.devices.values.find(d => d.address === address);
        return d?.name || d?.deviceName || "Bluetooth headphones";
    }

    function _current(): var {
        const now = {};
        if (_jack ?? ("jack" in _known))
            now["jack"] = "Headphones";
        for (const a of _btConnected) {
            if (a in _known || _btOutputs.includes(a))
                now[a] = _btName(a);
        }
        return now;
    }

    // Pause at once, without waiting for things to settle, so that as little
    // as possible plays on the speakers.
    function _pauseIfUnplugged(): void {
        if (!Settings.data.audioPauseOnDisconnect || !_started || _paused)
            return;
        if (_knownDefault === "" || Object.keys(_current()).length > 0)
            return;
        _paused = true;
        for (const p of Mpris.players.values) {
            if (p.isPlaying && p.canPause)
                p.pause();
        }
    }

    function _settled(): void {
        const before = _known;
        const now = _current();
        const source = Audio.source?.name ?? "";
        const added = Object.keys(now).filter(id => !(id in before) && (id !== "jack" || _jackKnown));
        const removed = Object.keys(before).filter(id => !(id in now));
        const sourceChanged = source !== "" && _knownSource !== "" && source !== _knownSource;

        _known = now;
        _knownDefault = _defaultId;
        if (source !== "")
            _knownSource = source;
        if (_jack !== null)
            _jackKnown = true;
        _paused = false;

        if (!_started || (added.length === 0 && removed.length === 0))
            return;

        // Swapping one for the other: the new one is the interesting part.
        connected = added.length > 0;
        deviceId = connected ? added[0] : removed[0];
        deviceName = connected ? now[deviceId] : before[deviceId];
        micChanged = sourceChanged;
        if (Settings.data.audioDeviceOsd)
            changed();
    }

    on_SignatureChanged: {
        // Remember headphones as the output right away: they can be unplugged
        // before things settle.
        if (_defaultId !== "")
            _knownDefault = _defaultId;
        _pauseIfUnplugged();
        settle.restart();
    }

    Timer {
        id: settle
        interval: 800
        running: true
        onTriggered: root._settled()
    }

    // Whatever is found while the panel starts was there before.
    Timer {
        interval: 5000
        running: true
        onTriggered: root._started = true
    }
}
