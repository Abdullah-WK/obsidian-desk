//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
// dev only (files starting with _ are not installed): the deck, the poster desktop and the
// launcher in a second process, for looking at changes without touching the running shell.
//   qs -p quickshell/onyx/_DeckHarness.qml      launcher: ONYX_HARNESS_LAUNCHER=1
import QtQuick
import Quickshell
import qs
import qs.bar
import qs.lock
import qs.launcher
import qs.widgets
import qs.notifications
import qs.osd
import qs.corners

ShellRoot {
    Lock {
        id: sessionLock
    }

    Launcher {
        id: launcher
        lock: sessionLock
        session: null
        wallpaper: null
        Component.onCompleted: if (Quickshell.env("ONYX_HARNESS_LAUNCHER") === "1") launcher.show()
    }

    Popups {}
    Osd {}
    Variants {
        model: Quickshell.screens
        Corners {
            required property ShellScreen modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens
        Bar {
            required property ShellScreen modelData
            screen: modelData
            lock: sessionLock
        }
    }
    Variants {
        model: Quickshell.screens
        Widgets {
            required property ShellScreen modelData
            screen: modelData
        }
    }
}
