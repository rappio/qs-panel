import QtQuick
import qs.config
import qs.services

BarButton {
    icon: "\u{f035b}" // nf-md-memory
    text: String(Sys.cpuPercent).padStart(2, "0") + "%" + (Sys.cpuTemp > 0 ? " " + Sys.cpuTemp + "°C" : "")
    accent: Sys.cpuTemp >= 90 ? Theme.red : Sys.cpuTemp >= 80 ? Theme.orange : Theme.blue
}
