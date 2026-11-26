import QtQuick
import qs.config
import qs.services

BarButton {
    highlighted: Power.menuOpen
    icon: "\u{f303}" // nf-linux-archlinux
    accent: Theme.yellow
    onClicked: Power.toggleMenu()
}
