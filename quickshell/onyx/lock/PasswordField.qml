pragma ComponentBehavior: Bound
// The password capsule: a glass pill whose orb is the user's picture (~/.face; a lock glyph
// without one; caps lock → red keyboard_capslock), a
// placeholder that gives way to dots on the first key, and an arrow that submits. The iridescent
// ring brightens while typing. Wrong: the edge and the placeholder turn error-red for 1.5 s and
// the pill shakes 3 px. Cooldown: a thin countdown line and "Wait n s".
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.components

Item {
    id: root

    required property var state
    property real s: 1

    readonly property int dots: state.pending > 0 ? state.pending : state.buffer.length
    readonly property bool typing: dots > 0

    implicitWidth: 420 * s
    implicitHeight: 56 * s

    Connections {
        target: root.state
        function onWrong(): void {
            shake.restart();
        }
    }

    Item {
        id: body
        width: parent.width
        height: parent.height

        SequentialAnimation {
            id: shake
            loops: 1
            NumberAnimation { target: body; property: "x"; to: -3; duration: Theme.shake / 5 }
            NumberAnimation { target: body; property: "x"; to: 3; duration: Theme.shake / 5 }
            NumberAnimation { target: body; property: "x"; to: -3; duration: Theme.shake / 5 }
            NumberAnimation { target: body; property: "x"; to: 3; duration: Theme.shake / 5 }
            NumberAnimation { target: body; property: "x"; to: 0; duration: Theme.shake / 5 }
        }

        Rectangle {
            id: pill
            anchors.fill: parent
            radius: height / 2
            color: Scheme.glassStrong
            border.width: 1
            border.color: root.state.failed || root.state.cooldown ? Scheme.error : Scheme.hair

            Behavior on border.color {
                ColorAnimation {
                    duration: Theme.colour
                }
            }
        }

        IriRing {
            visible: !(root.state.failed || root.state.cooldown)
            radius: pill.radius
            opacity: root.state.unlocking || root.typing ? 1 : 0.55

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.colour
                }
            }
        }

        // cooldown countdown line
        Rectangle {
            x: 30 * root.s
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6 * root.s
            height: 2
            radius: 1
            width: root.state.cooldown ? (parent.width - 60 * root.s) * (root.state.cooldownLeft / 10) : 0
            color: Scheme.error
            visible: root.state.cooldown
        }

        ClippingRectangle {
            id: orb
            x: 8 * root.s
            width: 40 * root.s
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            color: root.state.capsLock ? Scheme.error : Scheme.fgSurface

            Image {
                id: face
                anchors.fill: parent
                visible: !root.state.capsLock && status === Image.Ready
                source: `file://${Quickshell.env("HOME")}/.face`
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(120, 120)
            }
            Icon {
                anchors.centerIn: parent
                visible: !face.visible
                text: root.state.capsLock ? "keyboard_capslock" : "lock"
                size: 20 * root.s
                fill: 1
                color: Scheme.fgPrimary
            }
        }

        Ink {
            text: root.state.cooldown ? `Wait ${Math.ceil(root.state.cooldownLeft)} s` : root.state.failed ? "Incorrect, try again" : root.state.capsLock ? "Caps lock is on" : "Enter password"
            size: 14 * root.s
            color: root.state.failed || root.state.cooldown ? Scheme.error : Scheme.fgSurfaceVariant
            anchors.left: orb.right
            anchors.leftMargin: 14 * root.s
            anchors.verticalCenter: parent.verticalCenter
            opacity: root.typing ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.dot
                }
            }
        }

        Row {
            anchors.left: orb.right
            anchors.leftMargin: 16 * root.s
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8 * root.s

            Repeater {
                model: Math.min(root.dots, 22)

                Rectangle {
                    width: 9 * root.s
                    height: 9 * root.s
                    radius: width / 2
                    color: Scheme.fgSurface
                    scale: 0.4
                    opacity: root.state.busy ? 0.6 : 1

                    Component.onCompleted: grow.start()

                    NumberAnimation on scale {
                        id: grow
                        running: false
                        to: 1
                        duration: Theme.dot
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.decel
                    }
                }
            }
        }

        Icon {
            anchors.right: parent.right
            anchors.rightMargin: 18 * root.s
            anchors.verticalCenter: parent.verticalCenter
            text: "arrow_forward"
            size: 20 * root.s
            color: root.typing || goHover.hovered ? Scheme.fgSurface : Scheme.outline

            HoverHandler {
                id: goHover
            }
            TapHandler {
                onTapped: root.state.submit()
            }
        }
    }
}
