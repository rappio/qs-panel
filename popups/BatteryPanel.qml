import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.ui

// Charge state, power profile, charge limit and peripheral batteries.
PopupPanel {
    name: "battery"
    panelWidth: 380

    content: ColumnLayout {
        id: root

        readonly property var b: BatteryState
        readonly property string profile: PowerProfiles.profile === PowerProfile.PowerSaver ? "saver" : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"

        spacing: 10

        Component.onCompleted: b.refreshLimit()

        RowLayout {
            Label {
                Layout.fillWidth: true
                text: "Battery"
                font.pixelSize: 16
                font.bold: true
            }
            Label {
                text: root.b.pct + "%"
                font.pixelSize: 16
                font.bold: true
                color: root.b.discharging && root.b.pct <= Settings.data.batteryCritical ? Theme.red : root.b.discharging && root.b.pct <= Settings.data.batteryLow ? Theme.yellow : Theme.fg
            }
        }

        Label {
            Layout.fillWidth: true
            color: Theme.fgMuted
            wrapMode: Text.WordWrap
            text: {
                const parts = [];
                const left = root.b.duration(root.b.secondsLeft);
                if (root.b.charging)
                    parts.push(left ? "Charging, " + left + " until full" : "Charging");
                else if (root.b.discharging)
                    parts.push(left ? left + " remaining" : "On battery");
                else if (root.b.limitSupported && root.b.chargeLimit < 100 && root.b.pct < 99)
                    parts.push("Plugged in, held at the charge limit");
                else
                    parts.push("Plugged in, fully charged");
                if (root.b.watts >= 0.1 && (root.b.charging || root.b.discharging))
                    parts.push(root.b.watts.toFixed(1) + " W");
                if (root.b.dev?.healthSupported)
                    parts.push("health " + Math.round(root.b.dev.healthPercentage) + "%");
                return parts.join(" · ");
            }
        }

        SectionTitle {
            text: "Power profile"
            Layout.topMargin: 4
        }
        Segmented {
            Layout.fillWidth: true
            options: [
                { value: "saver", label: "Saver" },
                { value: "balanced", label: "Balanced" }
            ].concat(PowerProfiles.hasPerformanceProfile ? [{ value: "performance", label: "Performance" }] : [])
            value: root.profile
            onPicked: value => PowerProfiles.profile = value === "saver" ? PowerProfile.PowerSaver : value === "performance" ? PowerProfile.Performance : PowerProfile.Balanced
        }
        Label {
            visible: PowerProfiles.degradationReason !== PerformanceDegradationReason.None
            Layout.fillWidth: true
            color: Theme.yellow
            wrapMode: Text.WordWrap
            text: "Performance is reduced: " + PerformanceDegradationReason.toString(PowerProfiles.degradationReason)
        }

        SectionTitle {
            visible: root.b.limitSupported
            text: "Charge limit · " + root.b.chargeLimit + "%"
            Layout.topMargin: 4
        }
        Segmented {
            visible: root.b.limitSupported
            Layout.fillWidth: true
            options: [
                { value: "60", label: "60%" },
                { value: "80", label: "80%" },
                { value: "100", label: "100%" }
            ]
            value: String(root.b.chargeLimit)
            onPicked: value => root.b.setChargeLimit(parseInt(value))
        }
        RowLayout {
            visible: root.b.limitSupported && root.b.chargeLimit < 100

            Label {
                Layout.fillWidth: true
                color: Theme.fgMuted
                wrapMode: Text.WordWrap
                text: "Stops charging at the limit to slow battery wear."
            }
            TextButton {
                text: "Charge fully once"
                onClicked: root.b.chargeFullyOnce()
            }
        }

        SectionTitle {
            visible: root.b.peripherals.length > 0
            text: "Devices"
            Layout.topMargin: 4
        }
        Repeater {
            model: root.b.peripherals

            RowLayout {
                id: row

                required property var modelData

                Layout.fillWidth: true

                Label {
                    Layout.fillWidth: true
                    text: row.modelData.model || UPowerDeviceType.toString(row.modelData.type)
                }
                Label {
                    text: Math.round(row.modelData.percentage * 100) + "%"
                    color: row.modelData.percentage <= 0.2 ? Theme.yellow : Theme.fgMuted
                }
            }
        }
    }
}
