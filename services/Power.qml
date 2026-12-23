pragma Singleton

import QtQuick
import Quickshell

// Session actions and the power menu's visibility.
Singleton {
    property bool menuOpen: false
    property double _closedAt: 0

    function toggleMenu(): void {
        if (!menuOpen && Date.now() - _closedAt < 200)
            return;
        menuOpen = !menuOpen;
    }

    onMenuOpenChanged: if (!menuOpen) _closedAt = Date.now()

    // displays opens the Displays popup. logout | reboot | poweroff go through scripts/panel-shutdown, which
    // detaches hyprshutdown from the panel's cgroup.
    function run(action: string): void {
        menuOpen = false;
        if (action === "displays")
            Popups.toggle("displays");
        else if (action === "lock")
            Quickshell.execDetached(["loginctl", "lock-session"]);
        else if (action === "suspend")
            Quickshell.execDetached(["systemctl", "suspend"]);
        else
            Quickshell.execDetached([Quickshell.shellPath("scripts/panel-shutdown"), action]);
    }
}
