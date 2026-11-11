pragma Singleton

import QtQuick
import Quickshell

// Whether the panel is keeping the session awake. The actual inhibitor lives
// in Bar.qml, because the protocol needs a window to attach to.
Singleton {
    property alias inhibited: state.inhibited

    PersistentProperties {
        id: state
        reloadableId: "idle"
        property bool inhibited: false
    }
}
