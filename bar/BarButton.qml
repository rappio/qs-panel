import QtQuick
import Quickshell.Widgets
import qs.config

// A pill showing one line of text that reacts to clicks and scrolling.
Pill {
    id: root

    property alias text: label.text
    property alias textColor: label.color
    property bool highlighted: false

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(bool up)

    color: highlighted ? Theme.elevated : Theme.bg

    WrapperMouseArea {
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => {
            if (event.button === Qt.RightButton)
                root.rightClicked();
            else if (event.button === Qt.MiddleButton)
                root.middleClicked();
            else
                root.clicked();
        }
        onWheel: event => root.scrolled(event.angleDelta.y > 0)

        BarText {
            id: label
        }
    }
}
