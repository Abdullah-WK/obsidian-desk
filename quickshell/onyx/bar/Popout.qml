pragma ComponentBehavior: Bound
// Shared popout container: one glass frame above the deck that fades/rises in and morphs its
// size and position when the active item changes. Closes 300 ms after the cursor leaves
// both the item and the frame.
import QtQuick
import qs

Item {
    id: root

    required property var host
    required property Item bar

    property var item: null
    property var anchorItem: null
    property Component content: null
    property bool settled: false

    readonly property bool open: item !== null
    readonly property alias hovered: hh.hovered
    readonly property alias frame: frame
    readonly property bool held: (item ? item.hot : false) || hh.hovered

    function show(it: var): void {
        closeT.stop();
        if (item === it)
            return;
        item = it;
        anchorItem = it;
        content = it.popout;
        settle.restart();
    }

    function hide(): void {
        item = null;
        settled = false;
        settle.stop();
    }

    onHeldChanged: {
        if (held)
            closeT.stop();
        else
            closeT.restart();
    }

    Timer {
        id: closeT
        interval: Theme.hoverGrace
        onTriggered: root.hide()
    }

    Timer {
        id: settle
        interval: Theme.popout + 20
        onTriggered: root.settled = true
    }

    anchors.fill: parent

    Rectangle {
        id: frame

        readonly property real contentW: loader.item ? loader.item.implicitWidth : 0
        readonly property real contentH: loader.item ? loader.item.implicitHeight : 0
        readonly property real targetW: Math.max(Theme.popoutMinWidth, contentW + Theme.popoutPadding * 2)
        readonly property real targetH: contentH + Theme.popoutPadding * 2
        readonly property real targetX: {
            const it = root.anchorItem;
            const barW = root.bar.width;
            if (!it)
                return Theme.barPadding;
            const p = it.mapToItem(root, 0, 0);
            // centred items stay centred; the rest hang from the edge that faces the nearer
            // screen side, whichever capsule the item lives in
            let x = p.x;
            if (it.align === "center")
                x = p.x + it.width / 2 - targetW / 2;
            else if (p.x + it.width / 2 > barW / 2)
                x = p.x + it.width - targetW;
            return Math.max(Theme.barPadding, Math.min(barW - Theme.barPadding - targetW, x));
        }

        width: targetW
        height: targetH
        x: targetX
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.deckZone + Theme.popoutGap + (root.open ? 0 : -6)
        opacity: root.open ? 1 : 0
        visible: opacity > 0
        color: Scheme.glassPop
        border.color: Scheme.hair
        border.width: 1
        radius: Theme.rPanel
        clip: true

        Behavior on width {
            enabled: root.settled
            NumberAnimation {
                duration: Theme.morph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.standard
            }
        }
        Behavior on height {
            enabled: root.settled
            NumberAnimation {
                duration: Theme.morph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.standard
            }
        }
        Behavior on x {
            enabled: root.settled
            NumberAnimation {
                duration: Theme.morph
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.standard
            }
        }
        Behavior on anchors.bottomMargin {
            NumberAnimation {
                duration: Theme.popout
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.decel
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Theme.popout
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.decel
            }
        }

        // 1 px inner highlight along the top edge (depth without shadows)
        Rectangle {
            x: 1
            y: 1
            width: parent.width - 2
            height: 1
            color: Scheme.alpha(Scheme.fgSurface, 0.05)
        }

        Loader {
            id: loader
            x: Theme.popoutPadding
            y: Theme.popoutPadding
            active: root.open || frame.opacity > 0
            sourceComponent: root.content
        }

        HoverHandler {
            id: hh
        }
    }
}
