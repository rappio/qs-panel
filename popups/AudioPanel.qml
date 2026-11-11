import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.ui

// Output and input devices (pick the default, set volume) and per-app volume.
PopupPanel {
    name: "audio"
    panelWidth: 440

    content: Flickable {
        implicitHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true

        ColumnLayout {
            id: column

            width: parent.width
            spacing: 10

            RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: "Sound"
                    font.pixelSize: 16
                    font.bold: true
                }
                TextButton {
                    text: "Mixer"
                    onClicked: {
                        Quickshell.execDetached(["pavucontrol"]);
                        Popups.close();
                    }
                }
            }

            SectionTitle {
                text: "Output"
            }
            Repeater {
                model: Audio.sinks

                AudioNodeRow {
                    required property var modelData
                    Layout.fillWidth: true
                    node: modelData
                    label: Audio.deviceName(modelData)
                    selectable: true
                    selected: modelData === Audio.sink
                    onPicked: Audio.setDefaultSink(modelData)
                }
            }

            SectionTitle {
                text: "Input"
                Layout.topMargin: 6
            }
            Label {
                visible: Audio.sources.length === 0
                text: "No input devices"
                color: Theme.fgMuted
            }
            Repeater {
                model: Audio.sources

                AudioNodeRow {
                    required property var modelData
                    Layout.fillWidth: true
                    node: modelData
                    label: Audio.deviceName(modelData)
                    icon: "\u{f036c}" // microphone
                    mutedIcon: "\u{f036d}"
                    selectable: true
                    selected: modelData === Audio.source
                    onPicked: Audio.setDefaultSource(modelData)
                }
            }

            SectionTitle {
                text: "Applications"
                Layout.topMargin: 6
            }
            Label {
                visible: Audio.streams.length === 0
                text: "Nothing is playing"
                color: Theme.fgMuted
            }
            Repeater {
                model: Audio.streams

                AudioNodeRow {
                    required property var modelData
                    Layout.fillWidth: true
                    node: modelData
                    label: Audio.streamName(modelData)
                }
            }
        }
    }
}
