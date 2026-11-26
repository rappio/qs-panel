import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.config

// An icon drawn in a single colour. Apps listed in AppIcons get their
// monochrome logo; anything else (and tray icons) is the regular icon with
// its colours replaced by the tint, shading kept.
Item {
    id: root

    property string appId: ""
    property string source: "" // regular icon, used when the app is not listed
    property color tint: Theme.fg
    property int implicitSize: 16
    readonly property string symbolic: AppIcons.lookup(appId)

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    // The logos are plain black shapes: push them to white, then colourise.
    Image {
        anchors.fill: parent
        visible: root.symbolic !== ""
        source: root.symbolic
        // Rasterised at the size it is shown (times the screen scale), so
        // thin details survive.
        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
        sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
        layer.enabled: true
        layer.effect: MultiEffect {
            brightness: 1
            colorization: 1
            colorizationColor: root.tint
        }
    }

    IconImage {
        anchors.fill: parent
        visible: root.symbolic === ""
        source: visible ? root.source : ""
        layer.enabled: true
        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: root.tint
            brightness: 0.25
        }
    }
}
