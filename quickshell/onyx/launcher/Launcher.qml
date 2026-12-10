pragma ComponentBehavior: Bound
// Onyx launcher: a glass sheet that rises out of the deck over a dimmed desktop. One search line
// at the bottom, up to eight rows stacked above it with the best match nearest the input.
//   text   → apps (fuzzy over name / generic name / keywords; most used first when empty)
//   >text  → desktop actions (lock, sleep, log out, reboot, power off, wallpaper, session, settings, screenshot, restart)
//   =expr  → calculator (Enter copies the result)
// ↑ / Tab walk up the list (away from the input), ↓ comes back, Enter runs, Esc clears then closes. Launch counts persist in ~/.config/onyx/launcher-usage.json.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.components
import qs.lock
import qs.services

Scope {
    id: root

    required property var lock
    required property var session
    required property var wallpaper

    property bool open: false
    property bool closing: false
    property string query: ""
    property int selected: 0
    property bool mouseArmed: false   // hover only steers the selection after the pointer has moved
    property var usage: ({})
    readonly property int maxRows: 8

    readonly property string mode: query.startsWith(">") ? "actions" : query.startsWith("=") ? "calc" : "apps"
    readonly property string term: mode === "apps" ? query.trim() : query.slice(1).trim()

    readonly property var actions: [
        { name: "Lock", hint: "onyx lock", icon: "lock", run: () => root.lock.engage() },
        { name: "Sleep", hint: "systemctl suspend", icon: "bedtime", run: () => Quickshell.execDetached(["systemctl", "suspend"]) },
        { name: "Log out", hint: Config.logoutCommand.join(" "), icon: "logout", run: () => Quickshell.execDetached(Config.logoutCommand) },
        { name: "Reboot", hint: "systemctl reboot", icon: "cached", run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { name: "Power off", hint: "systemctl poweroff", icon: "power_settings_new", run: () => Quickshell.execDetached(["systemctl", "poweroff"]) },
        { name: "Session screen", hint: "super + esc", icon: "grid_view", run: () => root.session.show() },
        { name: "Wallpaper", hint: "super + shift + w", icon: "image", run: () => root.wallpaper.show() },
        { name: "Shell settings", hint: "caelestia nexus", icon: "settings", run: () => Quickshell.execDetached(["caelestia", "shell", "nexus", "open"]) },
        { name: "Screenshot", hint: "caelestia screenshot", icon: "screenshot_region", run: () => Quickshell.execDetached(["caelestia", "screenshot"]) },
        { name: "Pin / unpin bar", hint: "super + shift + b", icon: "push_pin", run: () => Runtime.barPinned = !Runtime.barPinned },
        { name: "Do not disturb", hint: Notifs.dnd ? "on → off" : "off → on", icon: "notifications_off", run: () => Notifs.toggleDnd() },
        { name: "Restart desktop", hint: "desk-restart", icon: "restart_alt", run: () => Quickshell.execDetached(["sh", "-c", "sleep 0.3; desk-restart"]) }
    ]

    // ---- matching ------------------------------------------------------------------
    function score(hay: string, needle: string): int {
        if (!needle)
            return 1;
        const h = hay.toLowerCase(), n = needle.toLowerCase();
        if (h === n)
            return 100;
        if (h.startsWith(n))
            return 80;
        const w = h.split(/[\s\-_./]+/);
        if (w.some(x => x.startsWith(n)))
            return 60;
        if (h.includes(n))
            return 40;
        // subsequence
        let i = 0;
        for (const ch of h) {
            if (ch === n[i])
                i++;
            if (i === n.length)
                return 15;
        }
        return 0;
    }

    readonly property var results: {
        if (mode === "calc") {
            const r = calc(term);
            return r === null ? [] : [{ kind: "calc", name: r, hint: term || "type an expression", icon: "calculate" }];
        }
        if (mode === "actions") {
            return actions.map(a => ({ kind: "action", name: a.name, hint: a.hint, icon: a.icon, s: score(a.name, term), run: a.run }))
                          .filter(a => a.s > 0).sort((a, b) => b.s - a.s).slice(0, maxRows);
        }
        const apps = DesktopEntries.applications.values;
        const list = [];
        for (const e of apps) {
            if (e.noDisplay)
                continue;
            const s = Math.max(score(e.name, term), score(e.genericName || "", term) - 10, ...(e.keywords || []).map(k => score(k, term) - 20));
            if (s <= 0)
                continue;
            list.push({ kind: "app", name: e.name, hint: e.genericName || e.comment || "", icon: e.icon, entry: e, s: s, used: usage[e.id] || 0 });
        }
        list.sort((a, b) => (b.s - a.s) || (b.used - a.used) || a.name.localeCompare(b.name));
        return list.slice(0, maxRows);
    }

    function calc(expr: string): var {
        if (!expr)
            return null;
        let e = expr.replace(/\^/g, "**").replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, "");
        e = e.replace(/\b(sqrt|sin|cos|tan|log|ln|abs|floor|ceil|round|pi|e)\b/gi, m => ({ ln: "Math.log", log: "Math.log10", pi: "Math.PI", e: "Math.E" })[m.toLowerCase()] ?? "Math." + m.toLowerCase());
        if (/[^0-9+\-*/%().\sMathPIElogsqrtincabfhurdE]/.test(e.replace(/Math\.\w+/g, "")))
            return null;
        try {
            const v = Function('"use strict"; return (' + e + ");")();
            if (typeof v !== "number" || !isFinite(v))
                return null;
            return Number.isInteger(v) ? String(v) : String(Math.round(v * 1e10) / 1e10);
        } catch (err) {
            return null;
        }
    }

    // ---- actions -------------------------------------------------------------------
    function show(): void {
        query = "";
        selected = 0;
        mouseArmed = false;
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

    function activate(): void {
        const r = results[selected];
        if (!r)
            return;
        if (r.kind === "app") {
            usage[r.entry.id] = (usage[r.entry.id] || 0) + 1;
            usageFile.setText(JSON.stringify(usage));
            if (r.entry.runInTerminal) {
                // DesktopEntry.execute() ignores Terminal=true; run it inside the configured terminal.
                Quickshell.execDetached({
                    command: Config.terminalCommand.concat(r.entry.command),
                    workingDirectory: r.entry.workingDirectory || Quickshell.env("HOME")
                });
            } else {
                r.entry.execute();
            }
        } else if (r.kind === "action") {
            r.run();
        } else if (r.kind === "calc") {
            Quickshell.execDetached(["sh", "-c", `printf '%s' "$1" | wl-copy`, "copy", r.name]);
        }
        hide();
    }

    onQueryChanged: selected = 0

    Timer {
        id: closeT
        interval: Theme.d(220) + 20
        onTriggered: {
            root.open = false;
            root.closing = false;
        }
    }

    FileView {
        id: usageFile
        path: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/onyx/launcher-usage.json`
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                root.usage = JSON.parse(text());
            } catch (e) {}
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
            WlrLayershell.namespace: "onyx-launcher"
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            onVisibleChanged: if (visible) surface.enter()

            FocusScope {
                id: surface

                anchors.fill: parent
                focus: true

                readonly property real s: width / 1920
                // how far below its resting place the sheet starts (it rises out of the deck)
                property real rise: 0

                function px(v: real): real {
                    return v * s;
                }

                function enter(): void {
                    content.opacity = 0;
                    surface.rise = px(18);
                    input.forceActiveFocus();
                    openAnim.restart();
                }

                Connections {
                    target: root
                    function onClosingChanged(): void {
                        if (root.closing)
                            closeAnim.restart();
                    }
                }

                Item {
                    id: content
                    anchors.fill: parent

                    // veil: dims the desktop; a click on it closes the launcher
                    Rectangle {
                        anchors.fill: parent
                        color: Scheme.veil

                        TapHandler {
                            onTapped: root.hide()
                        }
                    }

                    HoverHandler {
                        onPointChanged: root.mouseArmed = true
                    }

                    // the sheet grows upward out of the middle capsule: results stack above the
                    // input with the best match nearest to it
                    Glass {
                        id: sheet

                        width: Math.min(surface.px(640), surface.width * 0.8)
                        height: panel.implicitHeight + surface.px(24)
                        radius: surface.px(30)
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.deckZone + surface.px(10) - surface.rise

                        IriRing {
                            radius: sheet.radius
                        }

                        // swallow clicks so they do not reach the veil
                        TapHandler {}

                        Column {
                            id: panel
                            x: surface.px(12)
                            y: surface.px(12)
                            width: parent.width - surface.px(24)
                            spacing: surface.px(10)

                            // results, reversed: index 0 (best) sits at the bottom
                            Column {
                                width: parent.width
                                spacing: 2
                                visible: root.results.length > 0

                                Repeater {
                                    model: root.results.slice().reverse()

                                    Rectangle {
                                        id: row
                                        required property var modelData
                                        required property int index
                                        readonly property int rank: root.results.length - 1 - index
                                        readonly property bool active: rank === root.selected

                                        width: parent.width
                                        height: surface.px(54)
                                        radius: height / 2
                                        color: active ? Scheme.fgSurface : rowHover.hovered ? Scheme.chip : "transparent"

                                        Rectangle {
                                            x: surface.px(8)
                                            width: surface.px(38)
                                            height: width
                                            radius: width / 2
                                            color: row.active ? Scheme.fgPrimary : Scheme.chip
                                            anchors.verticalCenter: parent.verticalCenter

                                            Loader {
                                                anchors.fill: parent
                                                anchors.margins: surface.px(8)
                                                active: row.modelData.kind === "app"
                                                sourceComponent: IconImage {
                                                    source: Quickshell.iconPath(row.modelData.icon || "", "application-x-executable")
                                                }
                                            }
                                            Icon {
                                                anchors.centerIn: parent
                                                visible: row.modelData.kind !== "app"
                                                text: row.modelData.icon
                                                size: surface.px(20)
                                                color: Scheme.fgSurface
                                            }
                                        }
                                        Ink {
                                            text: row.modelData.name
                                            size: surface.px(row.modelData.kind === "calc" ? 18 : 15)
                                            mono: row.modelData.kind === "calc"
                                            font.weight: row.active ? 650 : 500
                                            color: row.active ? Scheme.fgPrimary : Scheme.secondary
                                            anchors.left: parent.left
                                            anchors.leftMargin: surface.px(60)
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: Math.min(implicitWidth, parent.width - surface.px(60) - hint.width - surface.px(34))
                                        }
                                        Ink {
                                            id: hint
                                            text: row.active ? "enter" : row.modelData.hint
                                            size: surface.px(12)
                                            color: row.active ? "#55524e" : Scheme.outline
                                            anchors.right: parent.right
                                            anchors.rightMargin: surface.px(20)
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: Math.min(implicitWidth, parent.width * 0.4)
                                            horizontalAlignment: Text.AlignRight
                                        }
                                        HoverHandler {
                                            id: rowHover
                                            onHoveredChanged: if (hovered && root.mouseArmed) root.selected = row.rank
                                        }
                                        TapHandler {
                                            onTapped: {
                                                root.selected = row.rank;
                                                root.activate();
                                            }
                                        }
                                    }
                                }
                            }

                            Ink {
                                visible: root.results.length === 0 && root.query.length > 0
                                text: root.mode === "calc" ? "…" : "Nothing matches"
                                size: surface.px(13)
                                color: Scheme.fgSurfaceVariant
                                height: surface.px(40)
                                leftPadding: surface.px(22)
                            }

                            // input line
                            Rectangle {
                                width: parent.width
                                height: surface.px(56)
                                radius: height / 2
                                color: Scheme.chip

                                Icon {
                                    id: searchGlyph
                                    text: root.mode === "calc" ? "calculate" : root.mode === "actions" ? "bolt" : "search"
                                    size: surface.px(22)
                                    color: Scheme.fgSurfaceVariant
                                    anchors.left: parent.left
                                    anchors.leftMargin: surface.px(20)
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                TextInput {
                                    id: input
                                    anchors.left: searchGlyph.right
                                    anchors.leftMargin: surface.px(12)
                                    anchors.right: parent.right
                                    anchors.rightMargin: surface.px(22)
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.family: Theme.ui
                                    font.pointSize: Math.max(1, surface.px(18) * 0.75)
                                    color: Scheme.fgSurface
                                    selectionColor: Scheme.primaryContainer
                                    selectedTextColor: Scheme.fgSurface
                                    cursorVisible: true
                                    clip: true
                                    text: root.query
                                    onTextChanged: root.query = text

                                    // the list is upside down: Up walks away from the input (worse
                                    // matches), Down comes back towards it
                                    Keys.onPressed: event => {
                                        switch (event.key) {
                                        case Qt.Key_Escape:
                                            if (text.length > 0)
                                                text = "";
                                            else
                                                root.hide();
                                            break;
                                        case Qt.Key_Up:
                                        case Qt.Key_Tab:
                                            root.selected = Math.min(root.results.length - 1, root.selected + 1);
                                            break;
                                        case Qt.Key_Down:
                                        case Qt.Key_Backtab:
                                            root.selected = Math.max(0, root.selected - 1);
                                            break;
                                        case Qt.Key_K:
                                            if (event.modifiers & Qt.ControlModifier) {
                                                root.selected = Math.min(root.results.length - 1, root.selected + 1);
                                                break;
                                            }
                                            return;
                                        case Qt.Key_J:
                                            if (event.modifiers & Qt.ControlModifier) {
                                                root.selected = Math.max(0, root.selected - 1);
                                                break;
                                            }
                                            return;
                                        case Qt.Key_Return:
                                        case Qt.Key_Enter:
                                            root.activate();
                                            break;
                                        default:
                                            return;
                                        }
                                        event.accepted = true;
                                    }

                                    Ink {
                                        visible: !input.text
                                        text: "Search apps    > actions    = calculator"
                                        size: surface.px(14)
                                        color: Scheme.outline
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }
                        }
                    }
                }

                ParallelAnimation {
                    id: openAnim
                    NumberAnimation {
                        target: content
                        property: "opacity"
                        to: 1
                        duration: Theme.d(200)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.decel
                    }
                    NumberAnimation {
                        target: surface
                        property: "rise"
                        to: 0
                        duration: Theme.d(260)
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
                        duration: Theme.d(200)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.accel
                    }
                    NumberAnimation {
                        target: surface
                        property: "rise"
                        to: surface.px(12)
                        duration: Theme.d(200)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.accel
                    }
                }
            }
        }
    }
}
