// Horizontal 0..1 slider: 6 px chip track, iridescent fill (or `accent` when one is set), 14 px knob.
// Press/drag sets, wheel steps by `step`. `interactive: false` makes a read-only meter
// (the OSD) whose fill animates.
import QtQuick
import qs

Item {
    id: root

    property real value: 0
    property real step: 0.05
    property bool interactive: true
    property color accent: Scheme.primary
    // the fill uses the iridescent sweep unless the caller picked its own accent colour
    readonly property bool plain: accent !== Scheme.primary

    signal moved(real v)

    implicitHeight: 18

    function set(v: real): void {
        root.moved(Math.max(0, Math.min(1, v)));
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Scheme.chipHi

        Rectangle {
            width: Math.round(Math.max(0, Math.min(1, root.value)) * parent.width)
            height: parent.height
            radius: 3
            color: root.accent
            gradient: root.plain ? null : fillSweep

            Sweep {
                id: fillSweep
            }

            Behavior on width {
                enabled: !root.interactive
                NumberAnimation {
                    duration: Theme.popout
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.standard
                }
            }
        }
    }
    Rectangle {
        visible: root.interactive
        x: Math.round(Math.max(0, Math.min(1, root.value)) * (parent.width - width))
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: Scheme.fgSurface
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.interactive
        onPressed: mouse => root.set(mouse.x / width)
        onPositionChanged: mouse => {
            if (pressed)
                root.set(mouse.x / width);
        }
    }
    WheelHandler {
        enabled: root.interactive
        onWheel: event => root.set(root.value + (event.angleDelta.y > 0 ? root.step : -root.step))
    }
}
