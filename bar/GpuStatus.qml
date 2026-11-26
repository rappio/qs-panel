import QtQuick
import qs.config
import qs.services

// Discrete GPU: dim while powered down, lit while awake. Click: details.
BarButton {
    visible: Gpu.present
    icon: "\u{f08ae}" // nf-md-expansion_card
    text: Gpu.awake ? "On" : "Off"
    accent: Gpu.awake ? Theme.purple : Theme.fgMuted
    highlighted: Popups.current === "gpu"
    onClicked: Popups.toggle("gpu")
}
