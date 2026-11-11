pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU load and package temperature, sampled every few seconds.
Singleton {
    id: root

    property int cpuPercent: 0
    property int cpuTemp: 0 // °C, 0 if unknown

    property double _idle: 0
    property double _total: 0

    function _sample(): void {
        // "cpu  user nice system idle iowait irq softirq steal ..."
        const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        if (f.length < 5)
            return;
        const idle = f[3] + f[4];
        const total = f.reduce((a, b) => a + b, 0);
        if (_total > 0 && total > _total)
            cpuPercent = Math.round(100 * (1 - (idle - _idle) / (total - _total)));
        _idle = idle;
        _total = total;
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            if (temp.path !== "")
                temp.reload();
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: root._sample()
    }

    // Thermal zone numbering is not stable across boots; find it by type.
    Process {
        command: ["sh", "-c", "grep -l x86_pkg_temp /sys/class/thermal/thermal_zone*/type | head -n1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (p !== "")
                    temp.path = p.replace(/type$/, "temp");
            }
        }
    }

    FileView {
        id: temp
        path: ""
        printErrors: false
        onLoaded: root.cpuTemp = Math.round(parseInt(text()) / 1000)
    }
}
