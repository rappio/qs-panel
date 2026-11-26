pragma Singleton

import QtQuick
import Quickshell

// Tokyo Night palette, as wayle used it.
Singleton {
    readonly property color bg: "#1f2335"
    readonly property color surface: "#24283b"
    readonly property color elevated: "#2f3348"
    readonly property color fg: "#c0caf5"
    readonly property color fgMuted: "#7f87b0"
    readonly property color primary: "#7aa2f7"
    readonly property color red: "#f7768e"
    readonly property color orange: "#ff9e64"
    readonly property color yellow: "#e0af68"
    readonly property color green: "#9ece6a"
    readonly property color blue: "#7dcfff"
    readonly property color purple: "#bb9af7"

    readonly property string fontFamily: "CaskaydiaCove Nerd Font Propo"
    readonly property int fontSize: 13

    // Bar: rounded-rectangle pills, proportional text, each module in its
    // own accent colour.
    readonly property string barFont: "Noto Sans"
    readonly property int barFontSize: 14
    readonly property int barIconSize: 19
    readonly property int barRadius: 8
    readonly property color barPill: "#2f3348"
    readonly property color barPillActive: "#414868"

    readonly property int barHeight: 36
    readonly property int barMargin: 4
    readonly property int pillPadding: 10
    readonly property int spacing: 6

    // QSP_BAR_EDGE=top puts the bar on the top edge, so it can run next to
    // wayle (which owns the bottom edge) during development.
    readonly property bool barOnTop: Quickshell.env("QSP_BAR_EDGE") === "top"
}
