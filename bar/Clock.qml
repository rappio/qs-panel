import QtQuick
import Quickshell
import qs.config
import qs.services

// Click: calendar and world clock.
BarButton {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    highlighted: Popups.current === "clock"
    icon: "\u{f00f0}" // nf-md-calendar_clock
    accent: Theme.primary
    text: Qt.formatDateTime(clock.date, "HH:mm ddd MMM dd")
    onClicked: Popups.toggle("clock")
}
