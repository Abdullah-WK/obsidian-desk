pragma ComponentBehavior: Bound
// The deck: three glass capsules on the bottom edge of one screen (power + status on the left,
// Arch / workspaces / clock in the middle, media + focused window on the right). Unpinned it hides below
// the edge and a 2 px hot zone reveals it. Popouts render inside this window, above the
// capsules, so nothing maps/unmaps. Blur comes from the Hyprland layer rule for onyx-bar.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.lock
import qs.services
import qs.components
import qs.bar.items

Scope {
    id: root

    required property ShellScreen screen
    required property Lock lock

    readonly property bool gameMode: GameMode.enabled
    readonly property bool pinned: Runtime.barPinned
    property bool revealed: false
    readonly property bool shown: !gameMode && (pinned || revealed)
    readonly property bool anyHover: hot.hovered || barHover.hovered || popout.hovered
    readonly property bool holding: anyHover || popout.open
    readonly property var openItem: popout.item
    onOpenItemChanged: Runtime.popoutOpen = openItem !== null

    function reveal(): void {
        if (gameMode)
            return;
        retract.stop();
        revealed = true;
    }

    function openPopout(item: var): void {
        popout.show(item);
    }

    function closePopout(): void {
        popout.hide();
    }

    onHoldingChanged: {
        if (holding) {
            retract.stop();
            revealed = true;
        } else {
            retract.restart();
        }
    }

    onPinnedChanged: {
        if (pinned) {
            revealed = true;
            barBody.forceActiveFocus();
        } else if (!holding) {
            retract.restart();
        }
    }

    onGameModeChanged: if (gameMode) {
        popout.hide();
        revealed = false;
    }

    Timer {
        id: retract
        interval: Theme.hoverGrace
        onTriggered: if (!root.pinned && !root.holding) root.revealed = false
    }

    HotZone {
        id: hot
        screen: root.screen
        enabled: !root.gameMode
        onEntered: {
            GameMode.check();
            root.reveal();
        }
    }

    PanelWindow {
        id: win

        screen: root.screen
        anchors {
            bottom: true
            left: true
            right: true
        }
        implicitHeight: Theme.deckZone + Theme.popoutSpace
        // pinned: reserve the strip so windows tile above it; hidden: no reserved space
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: root.pinned && !root.gameMode ? Theme.deckZone : 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "onyx-bar"
        WlrLayershell.keyboardFocus: root.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        // Input mask: the three capsules and the open popout. It follows the slide offset
        // explicitly: an item-based Region does not track a translated parent.
        mask: Region {
            regions: [
                Region {
                    x: leftCap.x
                    y: slide.y + barBody.y + leftCap.y
                    width: leftCap.width
                    height: leftCap.height
                },
                Region {
                    x: midCap.x
                    y: slide.y + barBody.y + midCap.y
                    width: midCap.width
                    height: midCap.height
                },
                Region {
                    x: rightCap.x
                    y: slide.y + barBody.y + rightCap.y
                    width: rightCap.width
                    height: rightCap.height
                },
                Region {
                    x: popout.frame.x
                    y: slide.y + popout.frame.y
                    width: popout.open ? popout.frame.width : 0
                    height: popout.open ? popout.frame.height : 0
                }
            ]
        }

        Item {
            id: slide

            width: parent.width
            height: parent.height
            y: root.shown ? 0 : Theme.hideOffset

            Behavior on y {
                NumberAnimation {
                    duration: Theme.barReveal
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root.shown ? Theme.decel : Theme.accel
                }
            }

            FocusScope {
                id: barBody

                width: parent.width
                height: Theme.deckZone
                anchors.bottom: parent.bottom

                Keys.onEscapePressed: Runtime.barPinned = false

                HoverHandler {
                    id: barHover
                }

                // 1 px hairline between logical groups
                component GroupSep: Rectangle {
                    width: 1
                    height: 15
                    color: Scheme.hair
                    anchors.verticalCenter: parent.verticalCenter
                }

                // one capsule: glass pill sized to its row
                component Capsule: Glass {
                    default property alias content: row.data
                    readonly property alias row: row

                    y: Theme.deckZone - Theme.deckMargin - Theme.deckHeight
                    width: row.implicitWidth + Theme.deckPad * 2
                    height: Theme.deckHeight

                    Row {
                        id: row
                        x: Theme.deckPad
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.s2
                    }
                }

                // left: the machine, power button in the corner
                Capsule {
                    id: leftCap
                    x: Theme.deckMargin

                    SessionItem {
                        id: sessItem
                        host: root
                    }
                    BatteryItem {
                        id: battItem
                        host: root
                    }
                    GroupSep {}
                    BrightnessItem {
                        id: brightItem
                        host: root
                    }
                    AudioItem {
                        id: audioItem
                        host: root
                    }
                    BluetoothItem {
                        id: btItem
                        host: root
                    }
                    WifiItem {
                        id: wifiItem
                        host: root
                    }
                    GroupSep {}
                    PerfItem {
                        id: perfItem
                        host: root
                    }
                    NotifsItem {
                        host: root
                    }
                    GroupSep {
                        visible: trayItem.visible
                    }
                    TrayItem {
                        id: trayItem
                        host: root
                    }
                }

                // middle: where you are
                Capsule {
                    id: midCap
                    x: Math.round((barBody.width - width) / 2)

                    ArchItem {
                        id: archItem
                        host: root
                    }
                    WorkspacesItem {
                        id: wsItem
                        host: root
                        screen: root.screen
                    }
                    GroupSep {}
                    ClockItem {
                        id: clock
                        host: root
                    }
                }

                // right: what is in front of you
                Capsule {
                    id: rightCap
                    x: barBody.width - width - Theme.deckMargin

                    MediaItem {
                        id: mediaItem
                        host: root
                    }
                    GroupSep {
                        visible: mediaItem.visible
                    }
                    ActiveWindowItem {
                        id: awItem
                        host: root
                        maxWidth: Math.max(80, barBody.width - (midCap.x + midCap.width) - Theme.deckMargin * 2 - 80 - (mediaItem.visible ? mediaItem.width + 24 : 0))
                    }
                }
            }

            Popout {
                id: popout
                host: root
                bar: barBody
            }
        }
    }
}
