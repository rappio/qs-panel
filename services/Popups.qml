pragma Singleton

import QtQuick
import Quickshell

// Which bar popup is open (one at a time). "" = none.
Singleton {
    property string current: ""
    property double _closedAt: 0
    property string _closed: ""

    function toggle(name: string): void {
        // The click that clears a popup's focus grab also reaches the bar
        // button under it; don't let that reopen the popup it just closed.
        if (current === "" && _closed === name && Date.now() - _closedAt < 200)
            return;
        current = current === name ? "" : name;
    }

    function close(): void {
        current = "";
    }

    onCurrentChanged: (function () {
            if (current === "")
                _closedAt = Date.now();
            else
                _closed = current;
        })()
}
