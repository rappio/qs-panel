import QtQuick
import qs.config
import qs.services

BarButton {
    highlighted: Power.menuOpen
    text: "\u{f0425}" // nf-md-power
    textColor: Theme.primary
    onClicked: Power.toggleMenu()
}
