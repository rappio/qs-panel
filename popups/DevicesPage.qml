import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.ui

ColumnLayout {
    id: page

    // Bridges, veth pairs, tunnels etc. are hidden unless asked for.
    property bool showVirtual: false
    readonly property var physical: ["ethernet", "wifi"]
    readonly property var shown: Net.devices.filter(d => d.type !== "loopback" && d.type !== "wifi-p2p" && (showVirtual || physical.includes(d.type)))

    spacing: 8

    RowLayout {
        Label {
            Layout.fillWidth: true
            text: "Show virtual devices"
            color: Theme.fgMuted
        }
        Toggle {
            checked: page.showVirtual
            onToggled: value => page.showVirtual = value
        }
    }

    ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 6
        model: page.shown

        delegate: Card {
            id: row

            required property var modelData
            readonly property bool up: modelData.state.startsWith("connected")

            width: ListView.view.width
            hoverable: false

            ColumnLayout {
                width: parent.width
                spacing: 6

                RowLayout {
                    spacing: 10

                    Glyph {
                        // ethernet / wifi / lan
                        text: row.modelData.type === "ethernet" ? "\u{f0200}" : row.modelData.type === "wifi" ? "\u{f05a9}" : "\u{f0317}"
                        color: row.up ? Theme.primary : Theme.fgMuted
                    }
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true

                        Label {
                            Layout.fillWidth: true
                            text: row.modelData.device
                            font.bold: true
                        }
                        Label {
                            Layout.fillWidth: true
                            color: Theme.fgMuted
                            font.pixelSize: Theme.fontSize - 2
                            text: row.modelData.type + " · " + row.modelData.state + (row.modelData.connection ? " · " + row.modelData.connection : "")
                        }
                    }
                    Toggle {
                        visible: page.physical.includes(row.modelData.type)
                        checked: row.up
                        onToggled: value => Net.setDeviceUp(row.modelData.device, value)
                    }
                }

                GridLayout {
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 2

                    Repeater {
                        model: [["IPv4", row.modelData.ip4.join(", ")], ["Gateway", row.modelData.gateway], ["DNS", row.modelData.dns.join(", ")], ["IPv6", row.modelData.ip6.join(", ")], ["MAC", row.modelData.mac]].filter(r => r[1] !== "")

                        // Two cells per entry: key and value. Click a value to copy it.
                        Item {
                            id: cell

                            required property var modelData

                            Layout.columnSpan: 2
                            Layout.fillWidth: true
                            implicitHeight: value.implicitHeight

                            Label {
                                id: key
                                width: 64
                                text: cell.modelData[0]
                                color: Theme.fgMuted
                                font.pixelSize: Theme.fontSize - 1
                            }
                            Label {
                                id: value
                                anchors.left: key.right
                                anchors.right: parent.right
                                text: cell.modelData[1]
                                font.pixelSize: Theme.fontSize - 1
                                wrapMode: Text.WrapAnywhere
                                elide: Text.ElideNone
                                color: copy.containsMouse ? Theme.primary : Theme.fg
                            }
                            MouseArea {
                                id: copy
                                anchors.fill: value
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached(["wl-copy", "--", cell.modelData[1]])
                            }
                        }
                    }
                }
            }
        }
    }
}
