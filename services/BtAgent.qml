pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Bluetooth pairing prompts. scripts/bt-agent is the BlueZ agent; this holds
// the prompt it is currently waiting on (see that script for the protocol).
Singleton {
    id: root

    // { id, kind, device, name, code?, service? } or null.
    property var request: null

    function reply(ok: bool, value: string): void {
        if (!request)
            return;
        if (request.kind !== "display")
            agent.write(JSON.stringify({ id: request.id, ok: ok, value: value }) + "\n");
        request = null;
    }

    Process {
        id: agent

        command: [Quickshell.shellPath("scripts/bt-agent")]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                let msg;
                try {
                    msg = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (msg.kind === "cancel") {
                    if (root.request?.id === msg.id)
                        root.request = null;
                } else {
                    root.request = msg;
                }
            }
        }
        onExited: {
            root.request = null;
            restart.start();
        }
    }

    Timer {
        id: restart
        interval: 5000
        onTriggered: agent.running = true
    }
}
