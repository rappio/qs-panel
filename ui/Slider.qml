import QtQuick
import qs.config

// Horizontal slider. `value` is what the system reports; while the user
// drags, the handle follows the pointer and `moved` carries the new value.
Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property real step: 0
    property color fill: Theme.primary
    readonly property bool pressed: area.pressed
    readonly property real shown: pressed ? _drag : value
    readonly property real _fraction: Math.max(0, Math.min(1, (shown - from) / (to - from)))
    property real _drag: 0

    signal moved(real value)

    function _set(x: real): void {
        const f = Math.max(0, Math.min(1, (x - handle.width / 2) / (width - handle.width)));
        let v = from + f * (to - from);
        if (step > 0)
            v = Math.round(v / step) * step;
        _drag = v;
        moved(v);
    }

    implicitWidth: 160
    implicitHeight: 20
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.elevated

        Rectangle {
            width: handle.x + handle.width / 2
            height: parent.height
            radius: parent.radius
            color: root.fill
        }
    }

    Rectangle {
        id: handle
        anchors.verticalCenter: parent.verticalCenter
        x: root._fraction * (root.width - width)
        width: 14
        height: 14
        radius: 7
        color: area.pressed || area.containsMouse ? Theme.fg : root.fill
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root._set(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                root._set(mouse.x);
        }
        onWheel: wheel => {
            const d = (root.step > 0 ? root.step : (root.to - root.from) / 20) * (wheel.angleDelta.y > 0 ? 1 : -1);
            root.moved(Math.max(root.from, Math.min(root.to, root.value + d)));
        }
    }
}
