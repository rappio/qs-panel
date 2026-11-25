import QtQuick
import Quickshell.Services.UPower
import qs.config
import qs.services

// Charge level. Click: battery popup. Right-click: cycle the power profile
// (saver → balanced → performance).
BarButton {
    readonly property int pct: BatteryState.pct
    readonly property bool plugged: BatteryState.charging || BatteryState.full
    readonly property string profileIcon: PowerProfiles.profile === PowerProfile.PowerSaver ? "  \u{f032a}" : PowerProfiles.profile === PowerProfile.Performance ? "  \u{f0e4e}" : "" // leaf / speedometer

    function cycle(): void {
        const order = [PowerProfile.PowerSaver, PowerProfile.Balanced];
        if (PowerProfiles.hasPerformanceProfile)
            order.push(PowerProfile.Performance);
        PowerProfiles.profile = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length];
    }

    visible: BatteryState.present
    // nf-md-battery_charging / battery_10..90 / battery
    text: (plugged ? "\u{f0084}" : pct >= 95 ? "\u{f0079}" : String.fromCodePoint(0xf007a + Math.max(0, Math.min(8, Math.floor(pct / 10) - 1)))) + "  " + pct + "%" + profileIcon
    textColor: !plugged && pct <= Settings.data.batteryCritical ? Theme.red : !plugged && pct <= Settings.data.batteryLow ? Theme.yellow : Theme.fg
    highlighted: Popups.current === "battery"
    onClicked: Popups.toggle("battery")
    onRightClicked: cycle()
}
