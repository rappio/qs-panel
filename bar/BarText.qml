import QtQuick
import qs.config

// Bar label. Tabular figures keep widths steady as numbers change.
Text {
    color: Theme.fg
    font.family: Theme.barFont
    font.pixelSize: Theme.barFontSize
    font.weight: Font.DemiBold
    font.features: ({ "tnum": 1 })
    verticalAlignment: Text.AlignVCenter
}
