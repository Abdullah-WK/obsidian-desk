pragma ComponentBehavior: Bound
// Notification popups: a column of glass cards at the top centre (nothing else lives up there
// now that the deck is on the bottom edge). Each card expires after
// Config.notifTimeoutMs (critical ones stay), pauses while hovered, closes on click or ×,
// and offers the sender's actions as pills. Drops in from above, fades out.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs
import qs.components
import qs.services

Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property ShellScreen modelData

            screen: modelData
            visible: Notifs.popups.length > 0 && !Notifs.dnd
            anchors {
                top: true
            }
            margins {
                top: 14
            }
            implicitWidth: 460
            implicitHeight: Math.max(1, column.implicitHeight)
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "onyx-notifs"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Column {
                id: column
                width: parent.width
                spacing: 8

                Repeater {
                    model: Notifs.popups.slice(0, Config.notifPopupsMax)

                    Item {
                        id: slot
                        required property int modelData
                        // null once the server closed the notification (it is deleteLater()'d then);
                        // the deferred Notifs.popups update removes this slot a turn later.
                        readonly property var n: Notifs.byId(modelData)
                        readonly property bool critical: n?.urgency === NotificationUrgency.Critical

                        width: parent.width
                        height: card.height
                        opacity: 0
                        y: -14

                        Component.onCompleted: enter.start()

                        ParallelAnimation {
                            id: enter
                            NumberAnimation {
                                target: slot
                                property: "opacity"
                                to: 1
                                duration: Theme.d(220)
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.decel
                            }
                            NumberAnimation {
                                target: slot
                                property: "y"
                                to: 0
                                duration: Theme.d(220)
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.decel
                            }
                        }

                        function leave(): void {
                            exit.start();
                        }

                        SequentialAnimation {
                            id: exit
                            NumberAnimation {
                                target: slot
                                property: "opacity"
                                to: 0
                                duration: Theme.d(160)
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.accel
                            }
                            ScriptAction {
                                script: Notifs.closePopup(slot.modelData)
                            }
                        }

                        Timer {
                            id: expiry
                            interval: (slot.n?.expireTimeout ?? 0) > 0 ? slot.n.expireTimeout : Config.notifTimeoutMs
                            running: !slot.critical && !hover.hovered
                            onTriggered: slot.leave()
                        }

                        Rectangle {
                            id: card
                            width: parent.width
                            height: body.implicitHeight + 28
                            radius: Math.min(28, height / 2)
                            color: Scheme.glassPop
                            border.width: 1
                            border.color: slot.critical ? Scheme.alpha(Scheme.error, 0.6) : Scheme.hair

                            Column {
                                id: body
                                x: 18
                                y: 14
                                width: parent.width - 36
                                spacing: 6

                                Row {
                                    width: parent.width
                                    spacing: 10

                                    Rectangle {
                                        width: 28
                                        height: 28
                                        radius: 14
                                        color: Scheme.chip
                                        anchors.verticalCenter: parent.verticalCenter
                                        Loader {
                                            anchors.fill: parent
                                            anchors.margins: 5
                                            active: !!slot.n && (slot.n.image !== "" || slot.n.appIcon !== "")
                                            sourceComponent: IconImage {
                                                source: !slot.n ? "" : slot.n.image !== "" ? slot.n.image : Quickshell.iconPath(slot.n.appIcon, "notifications")
                                            }
                                        }
                                        Icon {
                                            anchors.centerIn: parent
                                            visible: !slot.n || (slot.n.image === "" && slot.n.appIcon === "")
                                            text: "notifications"
                                            size: 17
                                            color: Scheme.fgSurfaceVariant
                                        }
                                    }
                                    Ink {
                                        text: slot.n?.summary || slot.n?.appName || ""
                                        size: 13
                                        font.weight: 500
                                        width: parent.width - 38 - meta.implicitWidth - 10 - 18
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Ink {
                                        id: meta
                                        mono: true
                                        text: (slot.n?.appName || "").toLowerCase()
                                        size: 10
                                        color: Scheme.outline
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                Ink {
                                    visible: text !== ""
                                    text: (slot.n?.body ?? "").replace(/<[^>]+>/g, "").replace(/\s+/g, " ").trim()
                                    size: 12
                                    color: Scheme.fgSurfaceVariant
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 4
                                    elide: Text.ElideRight
                                    lineHeight: 1.2
                                }

                                Row {
                                    visible: (slot.n?.actions.length ?? 0) > 0
                                    spacing: 6
                                    Repeater {
                                        model: slot.n ? slot.n.actions : []
                                        Rectangle {
                                            id: chip
                                            required property NotificationAction modelData
                                            required property int index
                                            // the first action reads as the main one
                                            readonly property bool main: index === 0
                                            width: chipText.implicitWidth + 28
                                            height: 30
                                            radius: 15
                                            color: main ? (chipHover.hovered ? "#ffffff" : Scheme.fgSurface) : chipHover.hovered ? Scheme.chipHi : Scheme.chip
                                            Ink {
                                                id: chipText
                                                anchors.centerIn: parent
                                                text: chip.modelData.text
                                                size: 12.5
                                                font.weight: chip.main ? 650 : 500
                                                color: chip.main ? Scheme.fgPrimary : Scheme.fgSurface
                                            }
                                            HoverHandler {
                                                id: chipHover
                                            }
                                            TapHandler {
                                                onTapped: {
                                                    if (slot.n)
                                                        chip.modelData.invoke();
                                                    slot.leave();
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // close
                            Icon {
                                text: "close"
                                size: 14
                                color: closeHover.hovered ? Scheme.fgSurface : Scheme.outline
                                opacity: hover.hovered ? 1 : 0
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 14
                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Theme.colour
                                    }
                                }
                                HoverHandler {
                                    id: closeHover
                                }
                                TapHandler {
                                    onTapped: {
                                        Notifs.dismiss(slot.modelData);
                                    }
                                }
                            }

                            HoverHandler {
                                id: hover
                            }
                            TapHandler {
                                onTapped: {
                                    const def = slot.n?.actions.find(a => a.identifier === "default");
                                    if (def)
                                        def.invoke();
                                    slot.leave();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
