import QtQuick
import qs.config
import qs.services

// Discrete GPU: dim while powered down, lit while awake. Click: details.
BarButton {
    visible: Gpu.present
    text: "\u{f08ae}  " + (Gpu.awake ? "on" : "off") // nf-md-expansion_card
    textColor: Gpu.awake ? Theme.fg : Theme.fgMuted
    highlighted: Popups.current === "gpu"
    onClicked: Popups.toggle("gpu")
}
