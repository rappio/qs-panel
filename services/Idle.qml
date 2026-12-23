pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Whether the panel is keeping the session awake.
//
// This takes a logind idle lock (systemd-inhibit --what=idle), which hypridle
// honours (ignore_systemd_inhibit = false). It is not the Wayland
// idle-inhibit protocol: Hyprland only honours that while the inhibiting
// surface is visible, and a fullscreen window hides the bar, so the screen
// locked during fullscreen video while the toggle was on.
Singleton {
    property alias inhibited: state.inhibited

    PersistentProperties {
        id: state
        reloadableId: "idle"
        property bool inhibited: false
    }

    // The lock is held while `cat` waits on our stdin. If the panel quits or
    // crashes, the pipe closes, cat exits and logind drops the lock, so it
    // cannot outlive the panel.
    Process {
        command: ["systemd-inhibit", "--what=idle", "--who=qs-panel", "--why=Idle inhibitor toggled on in the panel", "--mode=block", "cat"]
        running: state.inhibited
        stdinEnabled: true
    }
}
