import QtQuick
import qs.config

// List row background with hover highlight; content goes in as children.
Rectangle {
    id: root

    default property alias content: inner.data
    property bool hoverable: true
    property int padding: 10
    signal clicked

    implicitHeight: inner.childrenRect.height + padding * 2
    radius: 10
    color: hoverable && area.containsMouse ? Theme.elevated : Theme.surface

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.hoverable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }

    Item {
        id: inner
        x: root.padding
        y: root.padding
        width: root.width - root.padding * 2
    }
}
