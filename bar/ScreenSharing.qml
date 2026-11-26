import QtQuick
import qs.config
import qs.services

// Shown while an app captures the screen or a window.
BarButton {
    visible: ScreenShare.active
    icon: "\u{f0118}" // nf-md-cast
    text: ScreenShare.window ? "Window" : "Screen"
    accent: Theme.red
}
