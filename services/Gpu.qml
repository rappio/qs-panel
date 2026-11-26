pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Discrete (NVIDIA) GPU: powered up or not, plus details for the popup.
//
// The power state is polled from sysfs, which does not wake the card.
// Everything else (`cardwire`, `nvidia-smi`) runs only while the popup is
// open, and `nvidia-smi` only when the card is already awake, so the panel
// never powers the card up or keeps it from powering down.
Singleton {
    id: root

    // "/sys/bus/pci/devices/0000:01:00.0", "" when there is no NVIDIA card.
    property string sysPath: ""
    readonly property bool present: sysPath !== ""
    readonly property string pci: sysPath.split("/").pop()
    property bool awake: false

    // Popup details.
    property bool detailsOpen: false
    property string mode: "" // cardwire mode, e.g. "Hybrid"
    property string name: ""
    property var holders: [] // [{ node: "/dev/nvidia0", users: ["app", …] }]
    property int temp: 0 // °C, 0 if unknown
    property int utilization: -1 // %
    property string memory: "" // "512 / 8188 MiB"

    // The popup's own probes show up as users of the card; leave them out.
    readonly property var _own: ["nvidia-smi", "cardwire"]

    function refreshDetails(): void {
        if (!present)
            return;
        modeProc.running = true;
        listProc.running = true;
        if (awake)
            smiProc.running = true;
        else {
            temp = 0;
            utilization = -1;
            memory = "";
        }
    }

    onDetailsOpenChanged: if (detailsOpen) refreshDetails()
    onAwakeChanged: if (detailsOpen) refreshDetails()

    Process {
        command: ["sh", "-c", "for d in /sys/bus/pci/devices/*; do read -r v < $d/vendor; read -r c < $d/class; case \"$v $c\" in '0x10de 0x03'*) echo $d; break;; esac; done"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.sysPath = text.trim()
        }
    }

    FileView {
        id: status
        path: root.present ? root.sysPath + "/power/runtime_status" : ""
        printErrors: false
        onLoaded: root.awake = text().trim() === "active"
    }

    Timer {
        interval: root.detailsOpen ? 2000 : 5000
        running: root.present
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            status.reload();
            if (root.detailsOpen)
                root.refreshDetails();
        }
    }

    Process {
        id: modeProc
        command: ["cardwire", "get"]
        stdout: StdioCollector {
            // "Current Mode: Hybrid"
            onStreamFinished: root.mode = (text.match(/Current Mode:\s*(\S+)/) ?? ["", ""])[1]
        }
    }

    // `cardwire list` maps the PCI address to cardwire's id, which `--lsof` needs.
    Process {
        id: listProc
        command: ["cardwire", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const row = text.split("\n").find(l => l.includes(root.pci));
                const m = row ? row.match(/^\s*(\d+)\s+(.*?)\s+[0-9a-f]{4}:/) : null;
                if (!m)
                    return;
                root.name = m[2];
                lsofProc.exec(["cardwire", "gpu", "--lsof", m[1]]);
            }
        }
    }

    Process {
        id: lsofProc
        stdout: StdioCollector {
            // `  /dev/nvidia0: ["app", "other"]`
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const m = line.match(/^\s*(\/\S+):\s*\[(.*)\]/);
                    if (!m)
                        continue;
                    const users = m[2].split(",").map(s => s.trim().replace(/^"|"$/g, "")).filter(s => s !== "" && !root._own.includes(s));
                    if (users.length > 0)
                        out.push({ node: m[1], users: users });
                }
                root.holders = out;
            }
        }
    }

    Process {
        id: smiProc
        command: ["nvidia-smi", "--query-gpu=temperature.gpu,utilization.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",").map(s => parseInt(s));
                if (f.length < 4 || isNaN(f[0]))
                    return;
                root.temp = f[0];
                root.utilization = f[1];
                root.memory = f[2] + " / " + f[3] + " MiB";
            }
        }
    }
}
