pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Backlight devices. `primary` is the one ~/.local/bin/brightness-smart.sh
// drives: the first ddcci* device (external monitor over DDC/CI) if present,
// otherwise intel_backlight. Changes are picked up from kernel uevents, so
// nothing polls.
Singleton {
    id: root

    property list<string> names: []
    readonly property var devices: instances.instances
    readonly property var primary: devices.find(d => d.name.startsWith("ddcci")) ?? devices.find(d => d.name === "intel_backlight") ?? devices[0] ?? null

    // Kept for the bar module and the OSD.
    readonly property string device: primary?.name ?? ""
    readonly property real fraction: primary?.fraction ?? 0

    // Emitted when the primary device's level changes after startup.
    signal changed

    function label(name: string): string {
        return name.startsWith("ddcci") ? "External monitor (" + name + ")" : name === "intel_backlight" ? "Laptop display" : name;
    }

    // Sets a device to `fraction` (0..1). Writes are coalesced so dragging a
    // slider does not queue a process per pixel (DDC/CI is slow).
    function set(name: string, fraction: real): void {
        _pending = { name: name, percent: Math.max(1, Math.round(fraction * 100)) };
        if (!setter.running)
            _flush();
    }

    property var _pending: null

    function _flush(): void {
        if (!_pending)
            return;
        setter.command = ["brightnessctl", "-q", "-d", _pending.name, "set", _pending.percent + "%"];
        _pending = null;
        setter.running = true;
    }

    function _list(text: string): void {
        // nvidia_0 exists on this laptop but does not drive any panel.
        const all = text.split("\n").filter(n => n !== "");
        names = all.filter(n => !n.startsWith("nvidia") || all.length === 1);
    }

    Process {
        id: setter
        onExited: root._flush()
    }

    Process {
        id: lister
        command: ["ls", "/sys/class/backlight"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root._list(text)
        }
    }

    Variants {
        id: instances
        model: root.names

        Scope {
            id: dev

            required property string modelData
            readonly property string name: modelData
            property int max: 1
            property int current: 0
            readonly property real fraction: max > 0 ? current / max : 0
            property bool announce: false

            function reload(announceChange: bool): void {
                announce = announceChange;
                cur.reload();
            }

            FileView {
                id: top
                path: "/sys/class/backlight/" + dev.name + "/max_brightness"
                blockLoading: true
                printErrors: false
            }

            FileView {
                id: cur
                path: "/sys/class/backlight/" + dev.name + "/brightness"
                printErrors: false
                onLoaded: {
                    const value = parseInt(text());
                    const limit = parseInt(top.text());
                    if (isNaN(value) || isNaN(limit))
                        return;
                    const differs = value !== dev.current;
                    dev.max = limit;
                    dev.current = value;
                    if (dev.announce && differs && root.primary === dev)
                        root.changed();
                    dev.announce = false;
                }
            }
        }
    }

    // KERNEL[1.2] change /devices/.../intel_backlight (backlight)
    Process {
        command: ["udevadm", "monitor", "--kernel", "--subsystem-match=backlight"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const m = line.match(/\/([^\/\s]+) \(backlight\)/);
                if (!m)
                    return;
                if (line.includes(" add ") || line.includes(" remove ")) {
                    lister.running = true; // a DDC device appeared or went away
                    return;
                }
                root.devices.find(d => d.name === m[1])?.reload(true);
            }
        }
    }
}
