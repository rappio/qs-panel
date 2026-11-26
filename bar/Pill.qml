import QtQuick
import Quickshell.Widgets
import qs.config

// Rounded background that sizes itself around a single child.
WrapperRectangle {
    color: Theme.barPill
    radius: Theme.barRadius
    leftMargin: Theme.pillPadding
    rightMargin: Theme.pillPadding
    implicitHeight: Theme.barHeight - Theme.barMargin * 2
}
