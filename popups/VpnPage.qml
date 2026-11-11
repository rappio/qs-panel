import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.ui

// WireGuard / VPN profiles known to NetworkManager, plus import from a file.
ColumnLayout {
    id: page

    property string kind: "wireguard"

    spacing: 8

    Label {
        visible: Net.vpns.length === 0
        Layout.fillWidth: true
        text: "No VPN or WireGuard profiles yet. Import a config file below."
        color: Theme.fgMuted
        wrapMode: Text.Wrap
        elide: Text.ElideNone
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: Net.vpns

        delegate: Card {
            id: row

            required property var modelData

            width: ListView.view.width
            hoverable: false

            RowLayout {
                width: parent.width
                spacing: 8

                Glyph {
                    text: "\u{f099d}" // shield-lock
                    color: row.modelData.active ? Theme.primary : Theme.fgMuted
                }
                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true

                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        font.bold: row.modelData.active
                    }
                    Label {
                        color: Theme.fgMuted
                        font.pixelSize: Theme.fontSize - 2
                        text: row.modelData.type + (row.modelData.autoconnect ? " · autoconnect" : "")
                    }
                }
                Toggle {
                    checked: row.modelData.active
                    onToggled: value => Net.setProfileActive(row.modelData.uuid, value)
                }
                IconButton {
                    icon: "\u{f01b4}" // delete
                    tint: Theme.red
                    enabled: !row.modelData.active
                    onClicked: Net.forgetProfile(row.modelData.uuid)
                }
            }
        }
    }

    Card {
        Layout.fillWidth: true
        hoverable: false

        ColumnLayout {
            width: parent.width
            spacing: 8

            RowLayout {
                spacing: 8
                Label {
                    Layout.fillWidth: true
                    text: "Import"
                    font.bold: true
                }
                TextButton {
                    text: "WireGuard"
                    primary: page.kind === "wireguard"
                    onClicked: page.kind = "wireguard"
                }
                TextButton {
                    text: "OpenVPN"
                    primary: page.kind === "openvpn"
                    onClicked: page.kind = "openvpn"
                }
            }
            RowLayout {
                spacing: 8
                Field {
                    id: path
                    Layout.fillWidth: true
                    placeholder: page.kind === "wireguard" ? "/path/to/wg0.conf" : "/path/to/client.ovpn"
                    onAccepted: importButton.clicked()
                }
                TextButton {
                    id: importButton
                    text: "Import"
                    enabled: path.text.trim() !== ""
                    onClicked: {
                        Net.importVpn(page.kind, path.text.trim().replace(/^~/, Quickshell.env("HOME")));
                        path.text = "";
                    }
                }
            }
        }
    }
}
