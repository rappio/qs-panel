import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets
import qs.config
import qs.services
import qs.ui

// Adapter power, scanning, and devices: connected, paired, and (while
// scanning) nearby ones that can be paired.
PopupPanel {
    id: panel

    name: "bluetooth"
    panelWidth: 420

    content: ColumnLayout {
        id: root

        readonly property var adapter: Bluetooth.defaultAdapter
        readonly property var all: adapter ? [...adapter.devices.values].sort((a, b) => a.name.localeCompare(b.name)) : []
        readonly property var connected: all.filter(d => d.connected)
        readonly property var paired: all.filter(d => !d.connected && (d.paired || d.bonded))
        // Unnamed devices show up as bare MAC addresses; keep the list readable.
        readonly property var nearby: all.filter(d => !d.connected && !d.paired && !d.bonded && d.deviceName !== "")

        spacing: 10

        // Stop scanning when the popup closes: it costs power and radio time.
        Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false

        RowLayout {
            spacing: 8

            Label {
                Layout.fillWidth: true
                text: "Bluetooth"
                font.pixelSize: 16
                font.bold: true
            }
            TextButton {
                visible: root.adapter?.enabled ?? false
                text: root.adapter?.discovering ? "Stop scan" : "Scan"
                primary: root.adapter?.discovering ?? false
                onClicked: root.adapter.discovering = !root.adapter.discovering
            }
            Toggle {
                enabled: root.adapter !== null
                checked: root.adapter?.enabled ?? false
                onToggled: value => root.adapter.enabled = value
            }
        }

        Label {
            visible: !root.adapter || !root.adapter.enabled
            text: !root.adapter ? "No Bluetooth adapter" : "Bluetooth is off"
            color: Theme.fgMuted
        }

        Flickable {
            visible: root.adapter?.enabled ?? false
            Layout.fillWidth: true
            implicitHeight: Math.min(lists.implicitHeight, 520)
            contentHeight: lists.implicitHeight
            clip: true

            ColumnLayout {
                id: lists

                width: parent.width
                spacing: 6

                SectionTitle {
                    visible: root.connected.length > 0
                    text: "Connected"
                }
                Repeater {
                    model: root.connected
                    delegate: deviceRow
                }

                SectionTitle {
                    visible: root.paired.length > 0
                    text: "Paired"
                    Layout.topMargin: 6
                }
                Repeater {
                    model: root.paired
                    delegate: deviceRow
                }

                SectionTitle {
                    visible: root.adapter?.discovering ?? false
                    text: "Nearby" + (root.nearby.length === 0 ? " · searching…" : "")
                    Layout.topMargin: 6
                }
                Repeater {
                    model: root.adapter?.discovering ? root.nearby : []
                    delegate: deviceRow
                }

                Label {
                    visible: root.all.length === 0 && !(root.adapter?.discovering ?? false)
                    text: "No devices yet. Press Scan to look for some."
                    color: Theme.fgMuted
                }
            }
        }

        Component {
            id: deviceRow

            Rectangle {
                id: row

                required property var modelData
                readonly property bool known: modelData.paired || modelData.bonded
                readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting

                Layout.fillWidth: true
                implicitHeight: 48
                radius: 10
                color: Theme.surface

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 8
                    spacing: 10

                    IconImage {
                        implicitSize: 22
                        source: Quickshell.iconPath(row.modelData.icon || "bluetooth", "bluetooth")
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Label {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            font.bold: row.modelData.connected
                        }
                        Label {
                            Layout.fillWidth: true
                            color: Theme.fgMuted
                            font.pixelSize: Theme.fontSize - 2
                            text: {
                                const parts = [];
                                if (row.modelData.pairing)
                                    parts.push("Pairing…");
                                else if (row.known || row.modelData.connected)
                                    parts.push(BluetoothDeviceState.toString(row.modelData.state));
                                else
                                    parts.push(row.modelData.address);
                                if (row.modelData.batteryAvailable)
                                    parts.push("battery " + Math.round(row.modelData.battery * 100) + "%");
                                return parts.join(" · ");
                            }
                        }
                    }
                    TextButton {
                        enabled: !row.busy || row.modelData.pairing
                        primary: !row.known && !row.modelData.pairing
                        text: row.modelData.pairing ? "Cancel" : !row.known ? "Pair" : row.modelData.connected ? "Disconnect" : "Connect"
                        onClicked: {
                            const d = row.modelData;
                            if (d.pairing)
                                d.cancelPair();
                            else if (!row.known) {
                                // Trust on pairing so the device can reconnect by itself later.
                                d.trusted = true;
                                d.pair();
                            } else if (d.connected)
                                d.disconnect();
                            else
                                d.connect();
                        }
                    }
                    IconButton {
                        visible: row.known
                        icon: "\u{f01b4}" // delete
                        tint: Theme.red
                        onClicked: row.modelData.forget()
                    }
                }
            }
        }
    }
}
