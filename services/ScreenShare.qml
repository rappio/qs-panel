pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// Whether an app is capturing the screen. Hyprland announces it on its event
// socket as `screencast>>STATE,OWNER` (owner: 0 monitor, 1 window).
Singleton {
    id: root

    property bool active: false
    property bool window: false // sharing a single window rather than a monitor

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "screencast")
                return;
            const f = event.data.split(",");
            root.active = f[0] === "1";
            root.window = f[1] === "1";
        }
    }
}
