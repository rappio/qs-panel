import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.config
import qs.services
import qs.ui

ColumnLayout {
    id: page

    // Name of the row whose actions / password form is open.
    property string expanded: ""
    property bool hiddenOpen: false

    function secured(net: var): bool {
        return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Owe;
    }

    function saved(net: var): bool {
        return net.known || Net.hasProfile(net.name);
    }

    function activate(net: var): void {
        if (net.connected || (secured(net) && !saved(net)))
            expanded = expanded === net.name ? "" : net.name;
        else if (net.known || !secured(net))
            net.connect();
        else
            Net.connectProfile(net.name);
    }

    readonly property var networks: [...Net.wifiNetworks].filter(n => n.name !== "").sort((a, b) => (b.connected - a.connected) || (saved(b) - saved(a)) || (b.signalStrength - a.signalStrength))

    spacing: 8

    RowLayout {
        Label {
            Layout.fillWidth: true
            text: !Net.wifi ? "No Wi-Fi adapter" : !Net.wifiEnabled ? "Wi-Fi is off" : page.networks.length + " networks"
            color: Theme.fgMuted
        }
        Toggle {
            enabled: Net.wifi !== null && Networking.wifiHardwareEnabled
            checked: Net.wifiEnabled
            onToggled: value => Net.setWifiEnabled(value)
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: Net.wifiEnabled ? page.networks : []

        delegate: Card {
            id: row

            required property var modelData
            readonly property bool open: page.expanded === modelData.name
            readonly property var details: Net.wifiDetails[modelData.name] ?? null

            width: ListView.view.width
            onClicked: page.activate(modelData)

            ColumnLayout {
                width: parent.width
                spacing: 8

                RowLayout {
                    spacing: 10

                    Glyph {
                        readonly property real s: row.modelData.signalStrength
                        text: s < 0.25 ? "\u{f091f}" : s < 0.5 ? "\u{f0922}" : s < 0.75 ? "\u{f0925}" : "\u{f0928}"
                        color: row.modelData.connected ? Theme.primary : Theme.fg
                    }
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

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
                                const parts = [WifiSecurityType.toString(row.modelData.security), Math.round(row.modelData.signalStrength * 100) + "%"];
                                if (row.details)
                                    parts.push(row.details.bands.join("/") + " GHz");
                                if (row.modelData.stateChanging || row.modelData.connected)
                                    parts.unshift(ConnectionState.toString(row.modelData.state));
                                else if (page.saved(row.modelData))
                                    parts.unshift("Saved");
                                return parts.join(" · ");
                            }
                        }
                    }
                    Glyph {
                        visible: page.secured(row.modelData)
                        text: "\u{f033e}" // lock
                        color: Theme.fgMuted
                        font.pixelSize: 13
                    }
                }

                // Access point in use.
                Label {
                    visible: row.open && row.modelData.connected && row.details !== null
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: Theme.fgMuted
                    font.pixelSize: Theme.fontSize - 2
                    text: row.details ? row.details.band + " GHz · channel " + row.details.channel + " · " + row.details.rate + " · " + row.details.bssid : ""
                }

                // Connected: actions. Unknown secured network: password form.
                RowLayout {
                    visible: row.open
                    spacing: 8

                    Field {
                        id: psk
                        Layout.fillWidth: true
                        visible: !row.modelData.connected
                        password: true
                        placeholder: "Password"
                        onVisibleChanged: if (visible) focusInput()
                        Component.onCompleted: if (visible && row.open) focusInput()
                        onAccepted: join.clicked()
                    }
                    TextButton {
                        id: join
                        visible: !row.modelData.connected
                        primary: true
                        text: "Connect"
                        enabled: psk.text.length >= 8
                        onClicked: {
                            row.modelData.connectWithPsk(psk.text);
                            page.expanded = "";
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                        visible: row.modelData.connected
                    }
                    TextButton {
                        visible: row.modelData.connected
                        text: "Disconnect"
                        onClicked: {
                            row.modelData.disconnect();
                            page.expanded = "";
                        }
                    }
                    // Drop the saved password and ask for it again.
                    TextButton {
                        visible: row.modelData.connected && page.secured(row.modelData) && page.saved(row.modelData)
                        text: "New password"
                        onClicked: {
                            // Forgetting rebuilds the list and destroys this
                            // row, so take what is needed first.
                            const net = row.modelData;
                            page.expanded = net.name;
                            if (net.known)
                                net.forget();
                            else
                                Net.forgetByName(net.name);
                        }
                    }
                    TextButton {
                        visible: row.modelData.connected && row.modelData.known
                        text: "Forget"
                        onClicked: {
                            row.modelData.forget();
                            page.expanded = "";
                        }
                    }
                }
            }
        }
    }

    // Hidden network
    Card {
        Layout.fillWidth: true
        visible: Net.wifiEnabled
        hoverable: !page.hiddenOpen
        onClicked: page.hiddenOpen = true

        ColumnLayout {
            width: parent.width
            spacing: 8

            RowLayout {
                spacing: 10
                Glyph {
                    text: "\u{f0415}" // plus
                }
                Label {
                    Layout.fillWidth: true
                    text: "Hidden network…"
                }
                IconButton {
                    visible: page.hiddenOpen
                    icon: "\u{f0156}" // close
                    implicitWidth: 22
                    implicitHeight: 22
                    onClicked: page.hiddenOpen = false
                }
            }
            RowLayout {
                visible: page.hiddenOpen
                spacing: 8

                Field {
                    id: hiddenSsid
                    Layout.fillWidth: true
                    placeholder: "Network name"
                }
                Field {
                    id: hiddenPsk
                    Layout.fillWidth: true
                    password: true
                    placeholder: "Password"
                    onAccepted: hiddenJoin.clicked()
                }
                TextButton {
                    id: hiddenJoin
                    primary: true
                    text: "Connect"
                    enabled: hiddenSsid.text !== ""
                    onClicked: {
                        Net.connectHidden(hiddenSsid.text, hiddenPsk.text);
                        page.hiddenOpen = false;
                    }
                }
            }
        }
    }
}
