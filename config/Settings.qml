pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// User settings, stored as JSON in the panel's state directory
// (~/.local/state/quickshell/by-shell/qs-panel/settings.json). Use
// `Settings.data.<name>`; assignments are written back to disk, and edits to
// the file are picked up live.
Singleton {
    readonly property alias data: adapter

    FileView {
        path: Quickshell.statePath("settings.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        // First run: create the file with the defaults below.
        onLoadFailed: writeAdapter()

        JsonAdapter {
            id: adapter

            // Night light. Mode: "off" | "on" | "schedule" | "sun".
            property string sunsetMode: "off"
            property string sunsetLastMode: "on" // what the quick toggle returns to
            property int sunsetTemperature: 4000 // K
            property int sunsetGamma: 90 // %
            property string sunsetFrom: "20:00" // schedule mode
            property string sunsetTo: "07:00"
            // "sun" mode follows sunset/sunrise at this position (set it in
            // the night light popup).
            property real latitude: 0
            property real longitude: 0

            // World clock (IANA names), shown below the local time.
            property list<string> timezones: ["UTC"]

            // Battery warnings fire when the charge falls to these levels (%).
            property int batteryLow: 20
            property int batteryCritical: 10

            // Apps (by notification app name) whose notifications show no popup.
            property list<string> mutedApps: []

            // Headphones (Bluetooth or 3.5 mm) connected or disconnected.
            property bool audioDeviceOsd: true // show it on the OSD
            property bool audioPauseOnDisconnect: false // pause media players
        }
    }
}
