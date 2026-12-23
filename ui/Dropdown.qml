import QtQuick
import QtQuick.Layouts
import qs.config

// A choice from a list that opens inline, below the button (no extra window).
// options: [{ value, label }]. Like Toggle, it does not change `value` itself:
// bind it to the real state and act in onPicked.
ColumnLayout {
    id: root

    property var options: []
    property var value
    property bool open: false
    property int maxListHeight: 220
    signal picked(var value)

    readonly property var current: options.find(o => o.value === value) ?? null

    spacing: 4
    opacity: enabled ? 1 : 0.4

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 8
        color: area.containsMouse || root.open ? Theme.elevated : Theme.surface

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: root.current?.label ?? "—"
            }
            Glyph {
                text: root.open ? "\u{f0143}" : "\u{f0140}" // chevron-up / chevron-down
                color: Theme.fgMuted
                font.pixelSize: 14
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.open = !root.open
        }
    }

    Rectangle {
        visible: root.open
        Layout.fillWidth: true
        implicitHeight: Math.min(list.contentHeight + 8, root.maxListHeight)
        radius: 8
        color: Theme.surface

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: 4
            clip: true
            model: root.options
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row

                required property var modelData
                readonly property bool selected: modelData.value === root.value

                width: ListView.view.width
                height: 28
                radius: 6
                color: rowArea.containsMouse ? Theme.elevated : "transparent"

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    text: row.modelData.label
                    color: row.selected ? Theme.primary : Theme.fg
                    font.bold: row.selected
                }
                MouseArea {
                    id: rowArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.open = false;
                        if (row.modelData.value !== root.value)
                            root.picked(row.modelData.value);
                    }
                }
            }
        }
    }
}
