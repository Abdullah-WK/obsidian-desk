// Arch glyph in archIce. Click → Caelestia launcher.
import QtQuick
import Quickshell
import qs
import qs.bar
import qs.bar.popouts
import qs.components
import qs.services

BarItem {
    id: root

    align: "center"
    orb: true
    popout: ArchPopout {
        host: root.host
    }
    onActivated: Quickshell.execDetached(["qs", "-c", "onyx", "ipc", "call", "launcher", "toggle"])

    Item {
        width: 16
        height: 16
        anchors.verticalCenter: parent.verticalCenter

        ArchGlyph {
            size: 16
            iridescent: true
        }
        // pending updates badge
        Rectangle {
            visible: Updates.count > 0
            x: 13
            y: -4
            width: 7
            height: 7
            radius: 3.5
            color: Scheme.archIce
            border.width: 1
            border.color: Scheme.background
        }
    }
}
