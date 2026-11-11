import QtQuick
import Quickshell.Services.UPower
import qs.config

// Charge level; click cycles the power profile (saver → balanced → performance).
BarButton {
    readonly property var dev: UPower.displayDevice
    readonly property int pct: Math.round((dev?.percentage ?? 0) * 100)
    readonly property bool charging: dev !== null && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)
    readonly property string profileIcon: PowerProfiles.profile === PowerProfile.PowerSaver ? "  \u{f032a}" : PowerProfiles.profile === PowerProfile.Performance ? "  \u{f0e4e}" : "" // leaf / speedometer

    function cycle(): void {
        const order = [PowerProfile.PowerSaver, PowerProfile.Balanced];
        if (PowerProfiles.hasPerformanceProfile)
            order.push(PowerProfile.Performance);
        PowerProfiles.profile = order[(order.indexOf(PowerProfiles.profile) + 1) % order.length];
    }

    visible: dev !== null && dev.isLaptopBattery
    // nf-md-battery_charging / battery_10..90 / battery
    text: (charging ? "\u{f0084}" : pct >= 95 ? "\u{f0079}" : String.fromCodePoint(0xf007a + Math.max(0, Math.min(8, Math.floor(pct / 10) - 1)))) + "  " + pct + "%" + profileIcon
    textColor: !charging && pct <= 15 ? Theme.red : !charging && pct <= 30 ? Theme.yellow : Theme.fg
    onClicked: cycle()
}
