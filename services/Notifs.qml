pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import qs.config

// Notification daemon state: history, live popups, Do Not Disturb.
Singleton {
    id: root

    // Everything not yet dismissed, newest first.
    readonly property var list: [...server.trackedNotifications.values].reverse()
    // Subset currently shown as popups.
    readonly property var popups: list.filter(n => _popupIds.includes(n.id))
    property var _popupIds: []

    property alias dnd: state.dnd
    property bool centerOpen: false
    property double _closedAt: 0

    function toggleDnd(): void {
        dnd = !dnd;
    }

    function toggleCenter(): void {
        // See Net.togglePanel: the click that clears the focus grab also lands on the bar.
        if (!centerOpen && Date.now() - _closedAt < 200)
            return;
        centerOpen = !centerOpen;
    }

    onCenterOpenChanged: {
        if (centerOpen)
            _popupIds = [];
        else
            _closedAt = Date.now();
    }

    // Muted apps still land in the notification center, but show no popup
    // (critical ones excepted, as with Do Not Disturb).
    function isMuted(app: string): bool {
        return app !== "" && Settings.data.mutedApps.includes(app);
    }

    function setMuted(app: string, on: bool): void {
        if (app === "" || on === isMuted(app))
            return;
        Settings.data.mutedApps = on ? [...Settings.data.mutedApps, app] : Settings.data.mutedApps.filter(a => a !== app);
        if (on)
            _popupIds = _popupIds.filter(id => !list.some(n => n.id === id && n.appName === app));
    }

    function hidePopup(n: var): void {
        _popupIds = _popupIds.filter(id => id !== n.id);
        if (n.transient)
            n.expire();
    }

    function clearAll(): void {
        for (const n of [...server.trackedNotifications.values])
            n.dismiss();
    }

    // HyDE's keyboardswitch.sh announces the new layout with notify-send;
    // the OSD already shows that.
    function _isLayoutNotice(n: var): bool {
        // notify-send -i lands in appIcon or in the image hint, depending on the path.
        return n.appName === "HyDE Alert" && (n.appIcon.endsWith("keyboard.svg") || n.image.endsWith("keyboard.svg"));
    }

    PersistentProperties {
        id: state
        reloadableId: "notifs"
        property bool dnd: false
    }

    NotificationServer {
        id: server

        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            if (root._isLayoutNotice(n))
                return; // left untracked, so it is dropped
            n.tracked = true;
            const show = !root.centerOpen && ((!root.dnd && !root.isMuted(n.appName)) || n.urgency === NotificationUrgency.Critical);
            const others = root._popupIds.filter(id => id !== n.id);
            root._popupIds = show ? [...others, n.id] : others;
        }
    }

    // ── DND also mutes chat apps ─────────────────────────────────────────
    // Slack and Teams play notification sounds through their own audio
    // streams, so DND alone never silences them. While DND is on, their
    // playback streams are muted; streams tagged as call audio are left alone.
    readonly property var _chatApps: /slack|teams/i
    readonly property var _callRoles: /communication|phone/i
    readonly property var _chatStreams: Pipewire.nodes.values.filter(n => {
        if (n.type !== PwNodeType.AudioOutStream || !n.audio)
            return false;
        const p = n.properties ?? {};
        if (_callRoles.test(p["media.role"] ?? ""))
            return false;
        return _chatApps.test([p["application.name"], p["application.process.binary"], p["pipewire.access.portal.app_id"]].join(" "));
    })

    PwObjectTracker {
        objects: root._chatStreams
    }

    Instantiator {
        model: root._chatStreams

        QtObject {
            required property var modelData
            readonly property bool want: root.dnd
            readonly property bool ready: modelData.ready

            function sync(): void {
                if (ready && modelData.audio)
                    modelData.audio.muted = want;
            }

            onWantChanged: sync()
            onReadyChanged: sync()
            Component.onCompleted: sync()
        }
    }
}
