import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.config
import qs.services
import qs.ui

// One notification: icon, app, summary, body, actions. Click dismisses; the
// bell mutes popups from that app.
Rectangle {
    id: root

    required property var notification
    readonly property string picture: {
        const n = notification;
        if (n.image !== "")
            return n.image;
        if (n.appIcon === "")
            return "";
        return n.appIcon.startsWith("/") ? "file://" + n.appIcon : Quickshell.iconPath(n.appIcon, true);
    }

    signal dismissed

    implicitHeight: content.implicitHeight + 20
    radius: 12
    color: Theme.surface
    border.width: 1
    border.color: notification.urgency === NotificationUrgency.Critical ? Theme.red : Theme.elevated

    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.dismissed();
            root.notification.dismiss();
        }
    }

    RowLayout {
        id: content

        x: 10
        y: 10
        width: parent.width - 20
        spacing: 10

        IconImage {
            visible: root.picture !== ""
            Layout.alignment: Qt.AlignTop
            implicitSize: 36
            source: root.picture
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                visible: root.notification.appName !== ""
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    text: root.notification.appName
                    color: Theme.fgMuted
                    font.pixelSize: Theme.fontSize - 2
                    elide: Text.ElideRight
                }
                // Mute / unmute popups from this app.
                IconButton {
                    readonly property bool muted: Notifs.isMuted(root.notification.appName)
                    implicitWidth: 22
                    implicitHeight: 22
                    icon: muted ? "\u{f009b}" : "\u{f009c}" // bell_off / bell_outline
                    tint: muted ? Theme.yellow : Theme.fgMuted
                    onClicked: Notifs.setMuted(root.notification.appName, !muted)
                }
            }
            Label {
                Layout.fillWidth: true
                text: root.notification.summary
                font.bold: true
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.notification.body
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                maximumLineCount: 5
                color: Theme.fg
            }
            RowLayout {
                visible: root.notification.actions.length > 0
                Layout.topMargin: 4
                spacing: 6

                Repeater {
                    model: root.notification.actions

                    TextButton {
                        required property var modelData
                        text: modelData.text
                        onClicked: {
                            root.dismissed();
                            modelData.invoke();
                        }
                    }
                }
            }
        }
    }
}
