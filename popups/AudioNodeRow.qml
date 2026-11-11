import QtQuick
import QtQuick.Layouts
import qs.config
import qs.ui

// One audio node: optional "default" selector, name, mute, volume slider.
ColumnLayout {
    id: root

    required property var node
    required property string label
    property bool selectable: false
    property bool selected: false
    property string icon: "\u{f057e}"
    property string mutedIcon: "\u{f0581}"

    signal picked

    readonly property bool muted: node.audio?.muted ?? false

    spacing: 2

    RowLayout {
        spacing: 8

        // Radio button: makes this the default device.
        Rectangle {
            visible: root.selectable
            implicitWidth: 16
            implicitHeight: 16
            radius: 8
            color: "transparent"
            border.width: 2
            border.color: root.selected ? Theme.primary : Theme.fgMuted

            Rectangle {
                anchors.centerIn: parent
                visible: root.selected
                width: 8
                height: 8
                radius: 4
                color: Theme.primary
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked()
            }
        }
        Label {
            Layout.fillWidth: true
            text: root.label
            font.bold: root.selected
            color: root.selectable && !root.selected ? Theme.fgMuted : Theme.fg
        }
        Label {
            text: Math.round(slider.shown * 100) + "%"
            color: root.muted ? Theme.fgMuted : Theme.fg
        }
    }

    RowLayout {
        spacing: 6

        IconButton {
            implicitWidth: 26
            implicitHeight: 26
            icon: root.muted ? root.mutedIcon : root.icon
            tint: root.muted ? Theme.fgMuted : Theme.primary
            onClicked: if (root.node.audio) root.node.audio.muted = !root.muted
        }
        Slider {
            id: slider
            Layout.fillWidth: true
            value: root.node.audio?.volume ?? 0
            step: 0.01
            fill: root.muted ? Theme.fgMuted : Theme.primary
            onMoved: value => {
                if (root.node.audio)
                    root.node.audio.volume = value;
            }
        }
    }
}
