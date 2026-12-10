// HH:mm in Inter Display bold, then "Thu 10 Dec" quieter. Popout: calendar.
import QtQuick
import Quickshell
import qs
import qs.bar
import qs.bar.popouts
import qs.components

BarItem {
    id: root

    align: "center"
    popout: CalendarPopout {
        host: root.host
    }
    contentSpacing: 10

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Ink {
        text: Qt.formatTime(clock.date, "HH:mm")
        size: 15
        font.family: Theme.display
        font.weight: 700
        font.features: ({ "tnum": 1 })
        tracking: -0.01
        color: Scheme.fgSurface
        anchors.verticalCenter: parent.verticalCenter
    }
    Ink {
        text: Qt.formatDate(clock.date, "ddd d MMM")
        size: Theme.barText
        color: root.hot ? Scheme.fgSurface : Scheme.fgSurfaceVariant
        anchors.verticalCenter: parent.verticalCenter
    }
}
