pragma ComponentBehavior: Bound
// Workspaces of this monitor: a fixed window of 5 round chips (shifts when the active workspace
// is past it). Empty: its number, faint. Occupied: a chip with the app icon of a window on that
// workspace. Active: a wider pill filled with the iridescent sweep (icon or number in dark).
// Scroll switches, tap focuses.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs
import qs.bar
import qs.components

BarItem {
    id: root

    required property ShellScreen screen

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property int activeId: monitor?.activeWorkspace?.id ?? 1
    readonly property int count: 5
    readonly property int first: activeId > count ? activeId - count + 1 : 1

    interactive: false
    contentSpacing: 0
    implicitWidth: pips.implicitWidth + 8

    function focusWorkspace(id: int): void {
        Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = "${id}" })` : `workspace ${id}`);
    }

    onScrolled: delta => {
        const next = Math.max(1, Math.min(10, activeId + (delta < 0 ? 1 : -1)));
        if (next !== activeId)
            focusWorkspace(next);
    }

    Row {
        id: pips
        spacing: 4
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: root.count

            Item {
                id: pip

                required property int index
                readonly property int wsId: root.first + index
                readonly property HyprlandWorkspace ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null
                readonly property bool active: root.activeId === wsId
                readonly property var windows: ws ? (ws.toplevels?.values ?? []) : []
                readonly property bool occupied: windows.length > 0
                // prefer the focused window of that workspace, else its first one
                readonly property var lead: windows.find(t => t.activated) ?? windows[0] ?? null
                readonly property string appClass: lead ? (lead.wayland?.appId || lead.lastIpcObject?.class || "") : ""

                width: active ? 42 : 26
                height: 26

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.morph
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.standard
                    }
                }

                // chip: iridescent when active, a quiet fill when occupied, nothing when empty
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: pip.occupied || hover.hovered ? Scheme.chip : "transparent"
                    gradient: pip.active ? sweep : null

                    Sweep {
                        id: sweep
                    }
                }

                AppIcon {
                    anchors.centerIn: parent
                    visible: pip.occupied && pip.appClass !== ""
                    appClass: pip.appClass
                    implicitSize: 15
                    opacity: pip.active ? 1 : 0.75
                }

                Ink {
                    anchors.centerIn: parent
                    visible: !(pip.occupied && pip.appClass !== "")
                    text: pip.wsId
                    size: 11.5
                    font.weight: pip.active ? 700 : 600
                    color: pip.active ? Scheme.fgPrimary : Scheme.outline
                }

                HoverHandler {
                    id: hover
                }
                TapHandler {
                    onTapped: root.focusWorkspace(pip.wsId)
                }
            }
        }
    }
}
