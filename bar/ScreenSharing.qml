import QtQuick
import qs.config
import qs.services

// Shown while an app captures the screen or a window.
BarButton {
    visible: ScreenShare.active
    text: "\u{f0118}" + (ScreenShare.window ? "  window" : "  screen") // nf-md-cast
    textColor: Theme.red
}
