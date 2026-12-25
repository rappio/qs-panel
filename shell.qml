//@ pragma UseQApplication
//@ pragma ShellId qs-panel

import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.osd
import qs.popups
import qs.services

ShellRoot {
    // One bar per connected monitor; created/destroyed on hotplug.
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Osd {}
    NetworkPanel {}
    NotificationPopups {}
    NotificationCenter {}
    PowerMenu {}
    BrightnessPanel {}
    AudioPanel {}
    BluetoothPanel {}
    NightLightPanel {}
    ClockPanel {}
    BatteryPanel {}
    GpuPanel {}
    DisplaysPanel {}
    PairingDialog {}

    // qs -c panel ipc call keyboard next|osd|caps
    // qs -c panel ipc call network toggle
    // qs -c panel ipc call network open wifi|devices|saved|vpn
    IpcHandler {
        target: "network"

        function open(tab: string): void {
            Net.panelTab = Math.max(0, ["wifi", "devices", "saved", "vpn"].indexOf(tab));
            Net.panelOpen = true;
        }

        function toggle(): void {
            Net.togglePanel();
        }
    }

    // qs -c panel ipc call dnd toggle|on|off|status
    IpcHandler {
        target: "dnd"

        function toggle(): void {
            Notifs.toggleDnd();
        }
        function on(): void {
            Notifs.dnd = true;
        }
        function off(): void {
            Notifs.dnd = false;
        }
        function status(): string {
            return Notifs.dnd ? "on" : "off";
        }
    }

    // qs -c panel ipc call notifications toggle|clear
    IpcHandler {
        target: "notifications"

        function toggle(): void {
            Notifs.toggleCenter();
        }
        function clear(): void {
            Notifs.clearAll();
        }
    }

    // qs -c panel ipc call popup toggle brightness|bluetooth|audio|nightlight|clock|battery|gpu|displays
    IpcHandler {
        target: "popup"

        function toggle(name: string): void {
            Popups.toggle(name);
        }
        function close(): void {
            Popups.close();
        }
    }

    // qs -c panel ipc call displays layout laptop|external|extend|mirror
    // qs -c panel ipc call displays keep|revert|status
    IpcHandler {
        target: "displays"

        function layout(name: string): void {
            Displays.setLayout(name);
        }
        function keep(): void {
            Displays.keep();
        }
        function revert(): void {
            Displays.revert();
        }
        function status(): string {
            return JSON.stringify({ layout: Displays.layout, pending: Displays.pending, countdown: Displays.countdown, prefs: Displays.prefs });
        }
    }

    // qs -c panel ipc call power menu
    IpcHandler {
        target: "power"

        function menu(): void {
            Power.toggleMenu();
        }
    }

    IpcHandler {
        target: "keyboard"

        // Switch to the next layout and show the OSD (use this from the keybind).
        function next(): void {
            Keyboard.next();
        }

        // Show the OSD for the current layout without switching.
        function osd(): void {
            Keyboard.manualSwitch();
        }

        // Caps Lock was pressed: refresh its state and show the OSD.
        function caps(): void {
            Keyboard.capsPressed();
        }
    }
}
