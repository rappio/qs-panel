import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.ui

// Bluetooth pairing prompt: PIN/passkey entry, code confirmation, or a code
// to type on the device. Centered on the focused monitor.
LazyLoader {
    active: BtAgent.request !== null

    PanelWindow {
        id: win

        readonly property var req: BtAgent.request
        readonly property string kind: req?.kind ?? ""
        readonly property bool needsInput: kind === "pin" || kind === "passkey"

        function accept(): void {
            if (needsInput && input.text === "")
                return;
            BtAgent.reply(true, input.text);
        }

        // Enter submits typed input only. Yes/no prompts can arrive
        // unprompted while the user is typing elsewhere, so they need a click.
        function enter(): void {
            if (needsInput)
                accept();
        }

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
        implicitWidth: 380
        implicitHeight: column.implicitHeight + 36
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-panel-pairing"
        // Take the keyboard only when there is something to type.
        WlrLayershell.keyboardFocus: needsInput ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: Theme.bg
            border.width: 1
            border.color: Theme.primary
            focus: true

            Keys.onEscapePressed: BtAgent.reply(false, "")
            Keys.onReturnPressed: win.enter()
            Keys.onEnterPressed: win.enter()

            ColumnLayout {
                id: column

                x: 18
                y: 18
                width: parent.width - 36
                spacing: 12

                RowLayout {
                    spacing: 10

                    Glyph {
                        text: "\u{f00af}" // bluetooth
                        color: Theme.primary
                    }
                    Label {
                        Layout.fillWidth: true
                        text: win.req?.name ?? ""
                        font.pixelSize: 16
                        font.bold: true
                        elide: Text.ElideRight
                    }
                }

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: Theme.fgMuted
                    text: win.kind === "pin" ? "Enter the PIN for this device." : win.kind === "passkey" ? "Enter the passkey shown on the device." : win.kind === "confirm" ? "Does the device show this code?" : win.kind === "display" ? "Type this code on the device, then press Enter there." : win.req?.service ? "Allow this device to connect?" : "Allow this device to pair?"
                }

                Label {
                    visible: (win.req?.code ?? "") !== ""
                    Layout.alignment: Qt.AlignHCenter
                    text: win.req?.code ?? ""
                    font.pixelSize: 30
                    font.bold: true
                    font.letterSpacing: 6
                }

                Field {
                    id: input

                    visible: win.needsInput
                    Layout.fillWidth: true
                    placeholder: win.kind === "pin" ? "PIN" : "Passkey"
                    onAccepted: win.accept()
                    onVisibleChanged: if (visible) focusInput()
                    Component.onCompleted: if (visible) focusInput()
                }

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 8

                    TextButton {
                        text: win.kind === "display" ? "Close" : win.kind === "confirm" ? "No" : "Cancel"
                        onClicked: BtAgent.reply(false, "")
                    }
                    TextButton {
                        visible: win.kind !== "display"
                        primary: true
                        text: win.kind === "confirm" ? "Yes" : win.kind === "authorize" ? "Allow" : "Pair"
                        onClicked: win.accept()
                    }
                }
            }
        }
    }
}
