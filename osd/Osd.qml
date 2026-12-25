import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// One on-screen display for everything: keyboard layout (manual switches
// only, see services/Keyboard.qml), Caps Lock, output volume, microphone,
// brightness, headphones connected or disconnected.
// The latest event replaces whatever is showing.
Scope {
    id: root

    property bool shown: false
    property string mode: "layout" // "layout" | "caps" | "slider" | "device"
    property string icon: ""
    property real value: 0
    property bool muted: false

    function showLayout(): void {
        mode = "layout";
        _show();
    }

    function showCaps(): void {
        mode = "caps";
        _show();
    }

    function showDevice(): void {
        mode = "device";
        _show();
    }

    function showSlider(icon: string, value: real, muted: bool): void {
        root.icon = icon;
        root.value = value;
        root.muted = muted;
        mode = "slider";
        _show();
    }

    function _show(): void {
        shown = true;
        hide.restart();
    }

    Timer {
        id: hide
        interval: root.mode === "device" ? 2500 : 1200 // more to read
        onTriggered: root.shown = false
    }

    Connections {
        target: Keyboard
        function onManualSwitch() {
            root.showLayout();
        }
        function onCapsToggled() {
            root.showCaps();
        }
    }

    Connections {
        target: AudioDevices
        function onChanged() {
            root.showDevice();
        }
    }

    // Headphones sync their volume right after connecting; that must not
    // replace the message about them.
    readonly property bool deviceBusy: AudioDevices.settling || (shown && mode === "device")

    Connections {
        target: Audio
        function onOutputChanged() {
            if (root.deviceBusy)
                return;
            const v = Audio.volume;
            // nf-md-volume_off / low / medium / high
            const icon = Audio.muted ? "\u{f0581}" : v < 0.34 ? "\u{f057f}" : v < 0.67 ? "\u{f0580}" : "\u{f057e}";
            root.showSlider(icon, v, Audio.muted);
        }
        function onInputChanged() {
            if (root.deviceBusy)
                return;
            // nf-md-microphone_off / microphone
            root.showSlider(Audio.micMuted ? "\u{f036d}" : "\u{f036c}", Audio.micVolume, Audio.micMuted);
        }
    }

    Connections {
        target: Brightness
        function onChanged() {
            root.showSlider("\u{f00df}", Brightness.fraction, false); // nf-md-brightness_6
        }
    }

    LazyLoader {
        active: root.shown

        PanelWindow {
            // Follow the focused monitor; falls back to the compositor's choice.
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null

            anchors.bottom: true
            margins.bottom: 140
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-panel-osd"
            color: "transparent"
            mask: Region {} // click-through

            implicitWidth: box.implicitWidth
            implicitHeight: box.implicitHeight

            Rectangle {
                id: box

                readonly property Item content: root.mode === "layout" ? layoutRow : root.mode === "caps" ? capsRow : root.mode === "device" ? deviceRow : sliderRow

                anchors.fill: parent
                implicitWidth: content.implicitWidth + 28
                implicitHeight: Math.max(72, content.implicitHeight + 24)
                radius: 18
                color: Theme.bg
                border.color: Theme.elevated
                border.width: 1

                RowLayout {
                    id: layoutRow

                    anchors.centerIn: parent
                    visible: root.mode === "layout"
                    spacing: 8

                    Repeater {
                        model: Keyboard.layouts

                        Rectangle {
                            id: cell

                            required property string modelData
                            required property int index
                            readonly property bool current: index === Keyboard.index

                            implicitWidth: 64
                            implicitHeight: 48
                            radius: 12
                            color: current ? Theme.primary : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: cell.modelData
                                color: cell.current ? Theme.bg : Theme.fgMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 22
                                font.bold: cell.current
                            }
                        }
                    }

                    Text {
                        visible: Keyboard.capsLock
                        text: "\u{f0632}" // nf-md-apple_keyboard_caps
                        color: Theme.red
                        font.family: Theme.fontFamily
                        font.pixelSize: 26
                        Layout.leftMargin: 4
                        Layout.rightMargin: 8
                    }
                }

                RowLayout {
                    id: capsRow

                    anchors.centerIn: parent
                    visible: root.mode === "caps"
                    spacing: 14

                    Text {
                        text: "\u{f0632}" // nf-md-apple_keyboard_caps
                        color: Keyboard.capsLock ? Theme.red : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 26
                    }

                    Text {
                        text: Keyboard.capsLock ? "Caps Lock on" : "Caps Lock off"
                        color: Keyboard.capsLock ? Theme.fg : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 20
                    }
                }

                RowLayout {
                    id: deviceRow

                    anchors.centerIn: parent
                    visible: root.mode === "device"
                    spacing: 14

                    Text {
                        // nf-md-headphones / headphones_off
                        text: AudioDevices.connected ? "\u{f02cb}" : "\u{f07ce}"
                        color: AudioDevices.connected ? Theme.primary : Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: 28
                    }

                    ColumnLayout {
                        spacing: 3

                        Text {
                            text: AudioDevices.deviceName + (AudioDevices.connected ? " connected" : " disconnected") + (AudioDevices.battery >= 0 ? " · battery " + Math.round(AudioDevices.battery * 100) + "%" : "")
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 17
                        }
                        Text {
                            text: "Output: " + (Audio.deviceName(Audio.sink) || "none") + " · " + (Audio.muted ? "muted" : Math.round(Audio.volume * 100) + "%")
                            // Yellow: connected, but the sound goes elsewhere.
                            color: AudioDevices.connected && !AudioDevices.isDefault ? Theme.yellow : Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }
                        Text {
                            visible: AudioDevices.micChanged
                            text: "Mic: " + (Audio.deviceName(Audio.source) || "none")
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }
                    }
                }

                RowLayout {
                    id: sliderRow

                    anchors.centerIn: parent
                    visible: root.mode === "slider"
                    spacing: 14

                    Text {
                        text: root.icon
                        color: root.muted ? Theme.fgMuted : Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 26
                        horizontalAlignment: Text.AlignHCenter
                        Layout.preferredWidth: 30
                    }

                    Rectangle {
                        Layout.preferredWidth: 220
                        Layout.preferredHeight: 8
                        radius: 4
                        color: Theme.elevated

                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, root.value))
                            height: parent.height
                            radius: parent.radius
                            color: root.muted ? Theme.fgMuted : root.value > 1 ? Theme.yellow : Theme.primary
                        }
                    }

                    Text {
                        text: Math.round(root.value * 100) + "%"
                        color: root.muted ? Theme.fgMuted : Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        horizontalAlignment: Text.AlignRight
                        Layout.preferredWidth: 48
                    }
                }
            }
        }
    }
}
