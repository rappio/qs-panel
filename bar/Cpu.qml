import QtQuick
import Quickshell
import qs.config
import qs.services

BarButton {
    text: "\u{f035b}  " + Sys.cpuPercent + "%" + (Sys.cpuTemp > 0 ? " " + Sys.cpuTemp + "°C" : "") // nf-md-memory
    textColor: Sys.cpuTemp >= 90 ? Theme.red : Sys.cpuTemp >= 80 ? Theme.yellow : Theme.fg
}
