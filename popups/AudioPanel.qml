import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import qs.ui

// Media controls, output and input devices (pick the default, set volume),
// per-app volume and apps that are recording.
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

            RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: "Device alerts"
                    color: Theme.fgMuted
                }
                Toggle {
                    checked: Settings.data.audioDeviceOsd
                    onToggled: value => Settings.data.audioDeviceOsd = value
                }
            }
            RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: "Pause media when headphones disconnect"
                    color: Theme.fgMuted
                }
                Toggle {
                    checked: Settings.data.audioPauseOnDisconnect
                    onToggled: value => Settings.data.audioPauseOnDisconnect = value
                }
            }

            // Media players: track and transport controls.
            Repeater {
                model: Audio.players

                Rectangle {
                    id: player

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: 56
                    radius: 10
                    color: Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 6
                        spacing: 8

                        Image {
                            visible: source != ""
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                            source: player.modelData.trackArtUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize.width: 80
                            sourceSize.height: 80
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Label {
                                Layout.fillWidth: true
                                text: player.modelData.trackTitle || player.modelData.identity
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Label {
                                Layout.fillWidth: true
                                text: [player.modelData.trackArtist, player.modelData.trackTitle ? player.modelData.identity : ""].filter(s => s).join(" · ") || (player.modelData.isPlaying ? "Playing" : "Paused")
                                color: Theme.fgMuted
                                font.pixelSize: Theme.fontSize - 2
                                elide: Text.ElideRight
                            }
                        }
                        IconButton {
                            enabled: player.modelData.canGoPrevious
                            icon: "\u{f04ae}" // skip_previous
                            onClicked: player.modelData.previous()
                        }
                        IconButton {
                            enabled: player.modelData.canTogglePlaying
                            icon: player.modelData.isPlaying ? "\u{f03e4}" : "\u{f040a}" // pause / play
                            tint: Theme.primary
                            onClicked: player.modelData.togglePlaying()
                        }
                        IconButton {
                            enabled: player.modelData.canGoNext
                            icon: "\u{f04ad}" // skip_next
                            onClicked: player.modelData.next()
                        }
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

            SectionTitle {
                visible: Audio.recording.length > 0
                text: "Recording"
                Layout.topMargin: 6
            }
            Repeater {
                model: Audio.recording

                AudioNodeRow {
                    required property var modelData
                    Layout.fillWidth: true
                    node: modelData
                    label: Audio.streamName(modelData)
                    icon: "\u{f036c}" // microphone
                    mutedIcon: "\u{f036d}"
                }
            }
        }
    }
}
