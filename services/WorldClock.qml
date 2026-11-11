pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// UTC offsets for the configured timezones. QML's JavaScript has no timezone
// database, so offsets come from `date` and are looked up for the instant
// being shown (they change with daylight saving time).
Singleton {
    id: root

    readonly property var zones: Settings.data.timezones
    property string localZone: ""
    // zone name → offset from UTC in minutes, valid for `instant`.
    property var offsets: ({})
    // Every IANA zone name, for the add-zone search. Loaded on first use.
    property list<string> allZones: []

    // The instant (ms) offsets are needed for; set by the clock popup.
    property double instant: Date.now()
    readonly property double _hour: Math.floor(instant / 3600000)
    on_HourChanged: lookup.restart()
    onZonesChanged: lookup.restart()

    function add(zone: string): void {
        if (zone !== "" && !zones.includes(zone))
            Settings.data.timezones = [...zones, zone];
    }

    function remove(zone: string): void {
        Settings.data.timezones = zones.filter(z => z !== zone);
    }

    function loadAllZones(): void {
        if (allZones.length === 0)
            lister.running = true;
    }

    // "Europe/Paris" → "Paris"
    function city(zone: string): string {
        return zone.split("/").pop().replace(/_/g, " ");
    }

    Timer {
        id: lookup
        interval: 120
        running: true
        onTriggered: {
            query.command = ["sh", "-c", 'e=$1; shift; echo "local $(date -d @$e +%z)"; for z; do [ -f "/usr/share/zoneinfo/$z" ] && echo "$z $(TZ=$z date -d @$e +%z)"; done', "sh", String(Math.floor(root.instant / 1000)), ...root.zones];
            query.running = true;
        }
    }

    Process {
        id: query
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) {
                    const m = /^(\S+) ([+-])(\d\d)(\d\d)$/.exec(line);
                    if (m)
                        out[m[1]] = (m[2] === "-" ? -1 : 1) * (parseInt(m[3]) * 60 + parseInt(m[4]));
                }
                root.offsets = out;
            }
        }
    }

    Process {
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.localZone = text.trim()
        }
    }

    Process {
        id: lister
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: root.allZones = text.split("\n").filter(z => z !== "")
        }
    }
}
