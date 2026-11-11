import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.ui

// Saved Wi-Fi and wired profiles: autoconnect, IPv4/DNS, forget.
ColumnLayout {
    id: page

    property string editing: "" // uuid of the profile whose editor is open
    property string confirming: "" // uuid awaiting a second click on delete

    spacing: 8

    Label {
        text: Net.saved.length + " saved profiles · toggle = connect automatically"
        color: Theme.fgMuted
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: Net.saved

        delegate: Card {
            id: row

            required property var modelData
            readonly property bool open: page.editing === modelData.uuid

            // Editor state, loaded from the profile when opened.
            property bool manual: false
            property bool portalMode: false

            width: ListView.view.width
            hoverable: false

            onOpenChanged: {
                if (!open)
                    return;
                Net.loadIp(modelData.uuid, ip => {
                    row.manual = ip.method === "manual";
                    row.portalMode = ip.portalMode;
                    address.text = ip.address;
                    gateway.text = ip.gateway;
                    dns.text = ip.dns;
                });
            }

            ColumnLayout {
                width: parent.width
                spacing: 8

                RowLayout {
                    spacing: 8

                    Glyph {
                        text: row.modelData.type === "802-3-ethernet" ? "\u{f0200}" : "\u{f05a9}"
                        color: row.modelData.active ? Theme.primary : Theme.fgMuted
                    }
                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        font.bold: row.modelData.active
                    }
                    Toggle {
                        checked: row.modelData.autoconnect
                        onToggled: value => Net.setAutoconnect(row.modelData.uuid, value)
                    }
                    IconButton {
                        icon: "\u{f0493}" // cog
                        active: row.open
                        onClicked: page.editing = row.open ? "" : row.modelData.uuid
                    }
                    IconButton {
                        // First click arms, second click deletes.
                        readonly property bool armed: page.confirming === row.modelData.uuid
                        icon: armed ? "\u{f012c}" : "\u{f01b4}" // check / delete
                        tint: Theme.red
                        onClicked: {
                            if (armed) {
                                Net.forgetProfile(row.modelData.uuid);
                                page.confirming = "";
                            } else {
                                page.confirming = row.modelData.uuid;
                            }
                        }
                    }
                }

                ColumnLayout {
                    visible: row.open
                    spacing: 6

                    // Applied immediately, independent of Save below.
                    RowLayout {
                        ColumnLayout {
                            spacing: 0
                            Layout.fillWidth: true
                            Label {
                                text: "Portal mode"
                            }
                            Label {
                                Layout.fillWidth: true
                                color: Theme.fgMuted
                                font.pixelSize: Theme.fontSize - 2
                                text: "Plain DNS from this network (no DoT/DNSSEC)"
                            }
                        }
                        Toggle {
                            checked: row.portalMode
                            onToggled: value => {
                                row.portalMode = value;
                                Net.setPortalMode(row.modelData.uuid, value, row.modelData.active ? row.modelData.device : "");
                            }
                        }
                    }

                    RowLayout {
                        Label {
                            Layout.fillWidth: true
                            text: "Manual IPv4 address"
                        }
                        Toggle {
                            checked: row.manual
                            onToggled: value => row.manual = value
                        }
                    }
                    Field {
                        id: address
                        Layout.fillWidth: true
                        visible: row.manual
                        placeholder: "Address/prefix, e.g. 192.168.1.50/24"
                    }
                    Field {
                        id: gateway
                        Layout.fillWidth: true
                        visible: row.manual
                        placeholder: "Gateway"
                    }
                    Field {
                        id: dns
                        Layout.fillWidth: true
                        placeholder: "DNS servers, comma separated (empty = automatic)"
                    }
                    RowLayout {
                        Label {
                            Layout.fillWidth: true
                            color: Theme.fgMuted
                            font.pixelSize: Theme.fontSize - 2
                            text: row.modelData.active ? "Applies to the live connection on save" : ""
                        }
                        TextButton {
                            primary: true
                            text: "Save"
                            enabled: !row.manual || address.text !== ""
                            onClicked: {
                                Net.saveIp(row.modelData.uuid, {
                                    method: row.manual ? "manual" : "auto",
                                    address: address.text.trim(),
                                    gateway: gateway.text.trim(),
                                    dns: dns.text.replace(/\s+/g, "")
                                }, row.modelData.active ? row.modelData.device : "");
                                page.editing = "";
                            }
                        }
                    }
                }
            }
        }
    }
}
