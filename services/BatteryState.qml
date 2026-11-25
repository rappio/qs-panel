pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

// Laptop battery: level, time remaining, charge limit (asusctl) and
// low/critical warnings.
Singleton {
    id: root

    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev !== null && dev.isLaptopBattery
    readonly property int pct: Math.round((dev?.percentage ?? 0) * 100)
    readonly property bool charging: dev !== null && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.PendingCharge)
    readonly property bool full: dev !== null && dev.state === UPowerDeviceState.FullyCharged
    readonly property bool discharging: present && UPower.onBattery
    // Seconds until empty (discharging) or full (charging); 0 when unknown.
    readonly property real secondsLeft: !dev ? 0 : charging ? dev.timeToFull : discharging ? dev.timeToEmpty : 0
    readonly property real watts: Math.abs(dev?.changeRate ?? 0)

    // Mice, keyboards, headsets… that report their own battery.
    readonly property var peripherals: UPower.devices.values.filter(d => !d.isLaptopBattery && !d.powerSupply && d.isPresent && d.type !== UPowerDeviceType.LinePower)

    // Charge limit in percent (100 = none); -1 when the laptop has no such control.
    property int chargeLimit: -1
    readonly property bool limitSupported: chargeLimit > 0

    function duration(seconds: real): string {
        if (seconds <= 0)
            return "";
        const m = Math.round(seconds / 60);
        return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min";
    }

    function refreshLimit(): void {
        limitFile.reload();
    }

    function setChargeLimit(percent: int): void {
        limitSet.exec(["asusctl", "battery", "limit", String(percent)]);
    }

    // Charge to 100% once, then return to the configured limit.
    function chargeFullyOnce(): void {
        limitSet.exec(["asusctl", "battery", "oneshot"]);
    }

    FileView {
        id: limitFile

        path: "/sys/class/power_supply/BAT1/charge_control_end_threshold"
        printErrors: false
        onLoaded: root.chargeLimit = parseInt(text()) || -1
        onLoadFailed: root.chargeLimit = -1
    }

    Process {
        id: limitSet
        onExited: limitFile.reload()
    }

    // --- warnings -----------------------------------------------------------
    // One notification each time the level falls to the low and to the
    // critical threshold; re-armed by plugging in or charging back above it.
    property int _warned: 0 // 0 none, 1 low, 2 critical

    function _check(): void {
        if (!present || !discharging) {
            if (_warned > 0)
                Quickshell.execDetached(["notify-send", "-a", "Battery", "-r", "91191", "-t", "1", "Battery", "Charging"]);
            _warned = 0;
            return;
        }
        const low = Settings.data.batteryLow;
        const critical = Settings.data.batteryCritical;
        const level = pct <= critical ? 2 : pct <= low ? 1 : 0;
        if (level > _warned) {
            const left = duration(secondsLeft);
            Quickshell.execDetached(["notify-send", "-a", "Battery", "-r", "91191", "-u", level === 2 ? "critical" : "normal", "-i", level === 2 ? "battery-caution" : "battery-low", level === 2 ? "Battery critical" : "Battery low", pct + "%" + (left ? " · " + left + " remaining" : "") + (level === 2 ? ". Plug in now." : "")]);
        }
        _warned = level;
    }

    onPctChanged: _check()
    onDischargingChanged: _check()
    onPresentChanged: _check()
}
