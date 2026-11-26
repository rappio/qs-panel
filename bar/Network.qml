import QtQuick
import qs.config
import qs.services

// Connection state at a glance; click opens the network panel.
BarButton {
    function wifiIcon(strength: real): string {
        // nf-md-wifi_strength_1..4
        return strength < 0.25 ? "\u{f091f}" : strength < 0.5 ? "\u{f0922}" : strength < 0.75 ? "\u{f0925}" : "\u{f0928}";
    }

    icon: {
        if (Net.airplane)
            return "\u{f001d}"; // airplane
        if (Net.wired)
            return "\u{f0317}"; // lan
        if (Net.activeWifi)
            return wifiIcon(Net.activeWifi.signalStrength);
        return Net.wifiEnabled ? "\u{f092f}" : "\u{f092e}"; // wifi_strength_outline / wifi_strength_off_outline
    }
    // "!" marks a captive portal; the shield an active VPN.
    text: Net.portal ? "!" : ""
    badge: Net.vpnActive ? "\u{f099d}" : ""
    accent: Net.portal ? Theme.yellow : Net.wired || Net.activeWifi ? Theme.primary : Theme.fgMuted
    highlighted: Net.panelOpen
    onClicked: Net.togglePanel()
}
