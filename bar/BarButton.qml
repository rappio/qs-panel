import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config

// A pill with an icon, a label and an optional trailing icon, all in one
// accent colour, that reacts to clicks and scrolling.
Pill {
    id: root

    property string icon: ""
    property string text: ""
    property string badge: "" // small trailing icon
    property color accent: Theme.fg
    property bool highlighted: false

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(bool up)

    color: highlighted ? Theme.barPillActive : Theme.barPill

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

        RowLayout {
            spacing: 7

            BarIcon {
                visible: root.icon !== ""
                text: root.icon
                color: root.accent
            }
            BarText {
                visible: root.text !== ""
                text: root.text
                color: root.accent
            }
            BarIcon {
                visible: root.badge !== ""
                text: root.badge
                color: root.accent
                font.pixelSize: Theme.barIconSize - 3
            }
        }
    }
}
