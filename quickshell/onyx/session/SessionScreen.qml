pragma ComponentBehavior: Bound
// Power menu: the desktop dimmed and blurred, and one glass sheet in the middle with a row of
// ring glyphs (lock · sleep · log out · reboot · power off). Super+Esc / Ctrl+Alt+Del toggle it; Esc closes.
// Keys: ←/→ Tab/Shift+Tab move, Enter/Space activates (hold on reboot/off), letters l s o r p.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.components
import qs.lock
import qs.services

Scope {
    id: root

    required property var lock

    property bool open: false
    property bool closing: false

    function show(): void {
        closing = false;
        open = true;
    }

    function hide(): void {
        if (!open || closing)
            return;
        closing = true;
        closeT.restart();
    }

    function toggle(): void {
        if (open)
            hide();
        else
            show();
    }

    function run(cmd: var): void {
        hide();
        Quickshell.execDetached(cmd);
    }

    Timer {
        id: closeT
        interval: Theme.d(260) + 20
        onTriggered: {
            root.open = false;
            root.closing = false;
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property ShellScreen modelData

            screen: modelData
            visible: root.open
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "onyx-session"
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            onVisibleChanged: if (visible) surface.enter()

            FocusScope {
                id: surface

                anchors.fill: parent
                focus: true

                readonly property real s: width / 1536
                readonly property list<Item> glyphs: [gLock, gSleep, gLogout, gReboot, gOff]

                function px(v: real): real {
                    return v * s;
                }

                function enter(): void {
                    content.opacity = 0;
                    content.scale = 1;
                    dots.opacity = 0;
                    row.y = px(24);
                    gLock.forceActiveFocus();
                    openAnim.restart();
                }

                function focusStep(d: int): void {
                    const i = glyphs.findIndex(g => g.activeFocus);
                    const n = (i < 0 ? 0 : i + d + glyphs.length) % glyphs.length;
                    glyphs[n].forceActiveFocus();
                }

                Keys.onPressed: event => {
                    if (event.isAutoRepeat)
                        return;
                    switch (event.key) {
                    case Qt.Key_Escape:
                    case Qt.Key_Q:
                        root.hide();
                        break;
                    case Qt.Key_Left:
                    case Qt.Key_Backtab:
                        focusStep(-1);
                        break;
                    case Qt.Key_Right:
                    case Qt.Key_Tab:
                        focusStep(1);
                        break;
                    case Qt.Key_L:
                        gLock.forceActiveFocus();
                        gLock.startHold();
                        break;
                    case Qt.Key_S:
                        gSleep.forceActiveFocus();
                        gSleep.startHold();
                        break;
                    case Qt.Key_O:
                        gLogout.forceActiveFocus();
                        gLogout.startHold();
                        break;
                    case Qt.Key_R:
                        gReboot.forceActiveFocus();
                        gReboot.startHold();
                        break;
                    case Qt.Key_P:
                        gOff.forceActiveFocus();
                        gOff.startHold();
                        break;
                    default:
                        return;
                    }
                    event.accepted = true;
                }
                Keys.onReleased: event => {
                    if (event.isAutoRepeat)
                        return;
                    if (event.key === Qt.Key_R)
                        gReboot.cancelHold();
                    else if (event.key === Qt.Key_P)
                        gOff.cancelHold();
                }

                Connections {
                    target: root
                    function onClosingChanged(): void {
                        if (root.closing)
                            closeAnim.restart();
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    // a dark veil: the desktop shows blurred behind it (onyx-session layer rule
                    // blurs anything at least half opaque)
                    color: Qt.rgba(0.02, 0.02, 0.05, 0.56)

                    TapHandler {
                        onTapped: root.hide()
                    }
                }

                Item {
                    id: content
                    anchors.fill: parent
                    transformOrigin: Item.Center

                    // stand-in for the old dot field (the glyphs still report hover to it)
                    Item {
                        id: dots
                        property bool glyphHover: false
                    }

                    // the sheet: one glass panel holding the five actions
                    Glass {
                        id: sheet
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -surface.px(8)
                        width: row.width + surface.px(112)
                        height: row.height + surface.px(132)
                        radius: surface.px(44)

                        IriRing {
                            radius: sheet.radius
                            opacity: 0.8
                        }
                        // swallow clicks so they do not reach the veil
                        TapHandler {}

                        Ink {
                            text: SysInfo.userHost + "  ·  up " + SysInfo.uptime + "  ·  esc to go back"
                            size: surface.px(12.5)
                            color: Scheme.fgSurfaceVariant
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: surface.px(24)
                        }
                    }

                    // glyph row, centred
                    Row {
                        id: row
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -surface.px(24)
                        spacing: surface.px(40)

                        component Entry: Column {
                            id: entry
                            required property string icon
                            required property string label
                            required property string hint
                            property bool hold: false
                            property color accent: Scheme.archIce
                            property var action: () => {}
                            readonly property alias glyph: g
                            spacing: surface.px(18)

                            Glyph {
                                id: g
                                icon: entry.icon
                                label: entry.hint
                                hold: entry.hold
                                accent: entry.accent
                                size: surface.px(84)
                                iconSize: surface.px(34)
                                scaleF: surface.s
                                onHotChanged: dots.glyphHover = hot
                                onActivated: entry.action()
                            }
                            Ink {
                                text: entry.label
                                size: surface.px(13)
                                font.weight: g.hot ? 600 : 400
                                color: g.hot ? Scheme.fgSurface : Scheme.fgSurfaceVariant
                                anchors.horizontalCenter: parent.horizontalCenter

                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.colour
                                    }
                                }
                            }
                        }

                        Entry {
                            id: gLockEntry
                            icon: "lock"
                            label: "Lock"
                            hint: "L"
                            accent: Scheme.glyphLock
                            action: () => {
                                root.hide();
                                root.lock.engage();
                            }
                        }
                        Entry {
                            id: gSleepEntry
                            icon: "bedtime"
                            label: "Sleep"
                            hint: "S"
                            accent: Scheme.glyphSleep
                            action: () => root.run(["systemctl", "suspend"])
                        }
                        Entry {
                            id: gLogoutEntry
                            icon: "logout"
                            label: "Log out"
                            hint: "O"
                            accent: Scheme.glyphLogout
                            action: () => root.run(Config.logoutCommand)
                        }
                        Entry {
                            id: gRebootEntry
                            icon: "cached"
                            label: "Reboot"
                            hint: "R · hold"
                            accent: Scheme.glyphReboot
                            hold: true
                            action: () => root.run(["systemctl", "reboot"])
                        }
                        Entry {
                            id: gOffEntry
                            icon: "power_settings_new"
                            label: "Power off"
                            hint: "P · hold"
                            accent: Scheme.glyphPower
                            hold: true
                            action: () => root.run(["systemctl", "poweroff"])
                        }
                    }

                    // aliases for keyboard handling
                    readonly property Item gLock: gLockEntry.glyph
                    readonly property Item gSleep: gSleepEntry.glyph
                    readonly property Item gLogout: gLogoutEntry.glyph
                    readonly property Item gReboot: gRebootEntry.glyph
                    readonly property Item gOff: gOffEntry.glyph
                }

                // ids used by the key handler
                readonly property Item gLock: content.gLock
                readonly property Item gSleep: content.gSleep
                readonly property Item gLogout: content.gLogout
                readonly property Item gReboot: content.gReboot
                readonly property Item gOff: content.gOff

                ParallelAnimation {
                    id: openAnim
                    NumberAnimation {
                        target: dots
                        property: "opacity"
                        to: 1
                        duration: Theme.d(200)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.decel
                    }
                    NumberAnimation {
                        target: content
                        property: "opacity"
                        to: 1
                        duration: Theme.d(220)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.decel
                    }
                    NumberAnimation {
                        target: row
                        property: "y"
                        to: 0
                        duration: Theme.d(500)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.decel
                    }
                }

                ParallelAnimation {
                    id: closeAnim
                    NumberAnimation {
                        target: content
                        property: "opacity"
                        to: 0
                        duration: Theme.d(260)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.accel
                    }
                    NumberAnimation {
                        target: content
                        property: "scale"
                        to: 0.965
                        duration: Theme.d(260)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.accel
                    }
                }
            }
        }
    }
}
