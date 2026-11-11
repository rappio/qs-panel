import QtQuick
import qs.config

// Round icon button; `active` gives it the accent fill.
Rectangle {
    id: root

    property string icon: ""
    property bool active: false
    property color tint: Theme.fg
    signal clicked

    implicitWidth: 30
    implicitHeight: 30
    radius: height / 2
    color: active ? Theme.primary : area.containsMouse ? Theme.elevated : "transparent"
    opacity: enabled ? 1 : 0.4

    Glyph {
        anchors.centerIn: parent
        text: root.icon
        color: root.active ? Theme.bg : root.tint
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
