import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services

// Connection state at a glance; click opens the network panel.
Pill {
    id: root

    function wifiIcon(strength: real): string {
        // nf-md-wifi_strength_1..4
        return strength < 0.25 ? "\u{f091f}" : strength < 0.5 ? "\u{f0922}" : strength < 0.75 ? "\u{f0925}" : "\u{f0928}";
    }

    readonly property string icon: {
        if (Net.airplane)
            return "\u{f001d}"; // airplane
        if (Net.wired)
            return "\u{f0200}"; // ethernet
        if (Net.activeWifi)
            return wifiIcon(Net.activeWifi.signalStrength);
        return Net.wifiEnabled ? "\u{f092f}" : "\u{f092e}"; // wifi_strength_outline / wifi_strength_off_outline
    }

    color: Net.panelOpen ? Theme.elevated : Theme.bg

    WrapperMouseArea {
        cursorShape: Qt.PointingHandCursor
        onClicked: Net.togglePanel()

        BarText {
            // Shield marks an active VPN; "!" a captive portal.
            text: root.icon + (Net.vpnActive ? "  \u{f099d}" : "") + (Net.portal ? "  !" : "")
            color: Net.portal ? Theme.yellow : Net.wired || Net.activeWifi ? Theme.fg : Theme.fgMuted
            font.pixelSize: Theme.fontSize + 2
        }
    }
}
