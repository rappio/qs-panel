import QtQuick
import Quickshell
import qs.services

// Click: calendar and world clock.
BarButton {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    highlighted: Popups.current === "clock"
    text: Qt.formatDateTime(clock.date, "HH:mm ddd MMM dd")
    onClicked: Popups.toggle("clock")
}
