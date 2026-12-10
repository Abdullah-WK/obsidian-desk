pragma ComponentBehavior: Bound
// Lock surface, Smoke deck: the current wallpaper dimmed and everything in one centred column:
// the clock, the date, a row of chips (weather, battery, waiting notifications), now playing,
// then the password capsule (the user's picture is its orb); the action glyphs sit centred on
// the bottom edge. No compositor blur exists on a session-lock surface, so glass here is the
// stronger tint. Sizes scale with width (s = width / 1920). The previous three-column lock is
// kept in _LockSurfaceClassic.qml (not installed).
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs
import qs.components
import qs.services

FocusScope {
    id: root

    required property var state
    property var screen: null

    readonly property real s: width / 1920
    // 24 h like the deck and the desktop poster unless lock.use24h is set to false in config.json
    readonly property bool use24h: Config.lockUse24h !== false
    readonly property string timeText: {
        if (use24h)
            return Qt.formatTime(clock.date, "HH:mm");
        const h = clock.date.getHours();
        return (((h + 11) % 12) + 1) + ":" + Qt.formatTime(clock.date, "mm");
    }
    readonly property bool typing: state.typing
    readonly property bool unlocking: state.unlocking
    property bool idle: false
    property bool glyphHover: false
    // the fingerprint glyph's pulse advances on a 30 fps timer, only while the sensor is waiting
    property real t: 0
    property string wallPath: ""

    function px(v: real): real {
        return v * s;
    }

    function wake(): void {
        if (idle)
            idle = false;
        idleT.restart();
    }

    focus: true

    Keys.onPressed: event => {
        wake();
        state.handleKey(event);
        event.accepted = true;
    }

    Component.onCompleted: {
        forceActiveFocus();
        playOpen();
    }

    onUnlockingChanged: if (unlocking)
        closeAnim.start()

    Connections {
        target: root.state
        function onActivity(): void {
            root.wake();
        }
    }

    Timer {
        id: tick
        interval: 33
        repeat: true
        running: root.state.fprintWaiting && !root.idle && !root.unlocking && !Config.reducedMotion && root.visible
        onTriggered: root.t += 0.033
    }

    Timer {
        id: idleT
        interval: 20000
        running: true
        onTriggered: root.idle = true
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    HoverHandler {
        onPointChanged: root.wake()
    }

    FileView {
        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/caelestia/wallpaper/path.txt`
        printErrors: false
        onLoaded: root.wallPath = text().trim()
    }

    // ---- data -------------------------------------------------------------------------
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool hasBattery: battery ? battery.isLaptopBattery : false
    readonly property real battPct: battery?.percentage ?? 0
    readonly property bool charging: battery ? (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged) : false
    readonly property bool lowBattery: battPct < 0.15 && !charging
    readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? null
    readonly property int waiting: Config.lockHideNotifs ? 0 : Notifs.list.length

    // ---- entrance block: fades in while sliding to its place ------------------------------
    component Block: Item {
        id: blk
        property real fromY: 24
        property int delay: 0
        property int dur: 500
        property real dy: fromY
        opacity: 0
        transform: Translate {
            y: blk.dy
        }
        function play(): void {
            anim.restart();
        }
        SequentialAnimation {
            id: anim
            PauseAnimation {
                duration: Theme.d(blk.delay)
            }
            ParallelAnimation {
                NumberAnimation {
                    target: blk
                    property: "opacity"
                    to: 1
                    duration: Theme.d(blk.dur)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.decel
                }
                NumberAnimation {
                    target: blk
                    property: "dy"
                    to: 0
                    duration: Theme.d(blk.dur)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.decel
                }
            }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string icon: ""
        property string value: ""
        property string label: ""
        property bool hot: false

        width: chipRow.implicitWidth + root.px(40)
        height: root.px(68)
        radius: root.px(20)
        color: Scheme.glassStrong
        border.width: 1
        border.color: Scheme.hair

        Row {
            id: chipRow
            x: root.px(20)
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.px(12)

            Icon {
                visible: chip.icon !== ""
                text: chip.icon
                size: root.px(26)
                color: chip.hot ? Scheme.error : Scheme.fgSurface
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                spacing: -1
                anchors.verticalCenter: parent.verticalCenter
                Ink {
                    text: chip.value
                    size: root.px(24)
                    font.family: Theme.display
                    font.weight: 600
                    font.features: ({ "tnum": 1 })
                    tracking: -0.01
                    color: chip.hot ? Scheme.error : Scheme.fgSurface
                }
                Ink {
                    text: chip.label
                    size: root.px(13)
                    color: Scheme.fgSurfaceVariant
                }
            }
        }
    }

    // ---- background: wallpaper, dimmed, with the poster's corner wash -------------------------
    // One item so the whole backdrop can dissolve on unlock: Hyprland keeps drawing the desktop
    // under a lock surface (misc:session_lock_xray), so fading this out reveals the session.
    Item {
        id: backdrop
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Scheme.background
        }
        Image {
            anchors.fill: parent
            source: root.wallPath !== "" ? "file://" + root.wallPath : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(Math.max(1, root.width), Math.max(1, root.height))
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.d(300)
                }
            }
        }
        Item {
            id: shade
            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.42)
            }
            // soft dark pool behind the centred column so it reads on bright wallpapers
            Shape {
                x: root.width / 2 - root.px(900)
                y: root.height * 0.42 - root.px(900) * 0.62
                width: root.px(1800)
                height: root.px(1800)
                transform: Scale {
                    yScale: 0.62
                }
                ShapePath {
                    strokeWidth: -1
                    fillGradient: RadialGradient {
                        centerX: root.px(900)
                        centerY: root.px(900)
                        focalX: root.px(900)
                        focalY: root.px(900)
                        centerRadius: root.px(900)
                        GradientStop {
                            position: 0
                            color: Qt.rgba(0, 0, 0, 0.42)
                        }
                        GradientStop {
                            position: 0.6
                            color: Qt.rgba(0, 0, 0, 0.2)
                        }
                        GradientStop {
                            position: 1
                            color: Qt.rgba(0, 0, 0, 0)
                        }
                    }
                    PathRectangle {
                        width: root.px(1800)
                        height: root.px(1800)
                    }
                }
            }
        }
    }

    Item {
        id: content
        anchors.fill: parent
        transformOrigin: Item.Center

        // ---- the centred column ---------------------------------------------------------
        Block {
            id: timeBlock
            x: Math.round((root.width - width) / 2)
            y: root.px(168)
            width: timeRow.implicitWidth
            height: timeRow.implicitHeight

            Row {
                id: timeRow
                spacing: root.px(14)

                Text {
                    text: root.timeText
                    font.family: Theme.display
                    font.pixelSize: root.px(190)
                    font.weight: 700
                    font.letterSpacing: root.px(-9)
                    font.features: ({ "tnum": 1 })
                    color: Scheme.fgSurface
                }
                Text {
                    visible: !root.use24h
                    text: clock.date.getHours() < 12 ? "am" : "pm"
                    font.family: Theme.display
                    font.pixelSize: root.px(44)
                    font.weight: 300
                    color: "#c9c6c1"
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: root.px(40)
                }
            }
        }
        Block {
            id: dayBlock
            delay: 100
            x: Math.round((root.width - width) / 2)
            y: root.px(392)
            width: dayText.implicitWidth
            height: dayText.implicitHeight

            Text {
                id: dayText
                text: Qt.formatDate(clock.date, "dddd d MMMM")
                font.family: Theme.display
                font.pixelSize: root.px(34)
                font.weight: 300
                font.letterSpacing: root.px(-0.5)
                color: "#dedbd6"
            }
        }

        Block {
            id: chipsBlock
            delay: 200
            x: Math.round((root.width - width) / 2)
            y: root.px(474)
            width: chipsCol.implicitWidth
            height: chipsCol.implicitHeight

            Column {
                id: chipsCol
                spacing: root.px(10)
                opacity: root.typing ? 0.45 : 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.d(200)
                    }
                }

                Row {
                    spacing: root.px(8)
                    anchors.horizontalCenter: parent.horizontalCenter

                    Chip {
                        visible: Config.lockShowWeather && Weather.ready
                        icon: Weather.icon
                        value: Weather.temp + "°"
                        label: Weather.condition
                    }
                    Chip {
                        visible: root.hasBattery
                        icon: root.charging ? "battery_charging_full" : root.lowBattery ? "battery_alert" : "battery_full"
                        value: Math.round(root.battPct * 100) + "%"
                        label: root.charging ? "charging" : "on battery"
                        hot: root.lowBattery
                    }
                    Chip {
                        visible: root.waiting > 0
                        icon: "notifications"
                        value: root.waiting
                        label: root.waiting === 1 ? "notification" : "notifications"
                    }
                }

                Rectangle {
                    visible: Config.lockShowMedia && root.player !== null
                    width: root.px(392)
                    height: root.px(68)
                    radius: root.px(22)
                    color: Scheme.glassStrong
                    border.width: 1
                    border.color: Scheme.hair
                    anchors.horizontalCenter: parent.horizontalCenter

                    ClippingRectangle {
                        x: root.px(12)
                        width: root.px(44)
                        height: width
                        radius: root.px(12)
                        color: Scheme.chip
                        anchors.verticalCenter: parent.verticalCenter

                        Image {
                            anchors.fill: parent
                            source: root.player?.trackArtUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(88, 88)
                        }
                    }
                    Ink {
                        x: root.px(70)
                        y: root.px(13)
                        width: parent.width - root.px(120)
                        text: root.player?.trackTitle || "Untitled"
                        size: root.px(14.5)
                        font.weight: 600
                    }
                    Ink {
                        x: root.px(70)
                        y: root.px(34)
                        width: parent.width - root.px(120)
                        text: root.player?.trackArtist || ""
                        size: root.px(13)
                        color: Scheme.fgSurfaceVariant
                    }
                    Icon {
                        anchors.right: parent.right
                        anchors.rightMargin: root.px(16)
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.player?.isPlaying ? "pause" : "play_arrow"
                        size: root.px(24)
                        fill: 1
                        color: Scheme.fgSurface

                        TapHandler {
                            onTapped: root.player?.togglePlaying()
                        }
                    }
                }
            }
        }

        // password capsule: directly under the column, wherever it ends
        Block {
            id: fieldBlock
            delay: 280
            x: Math.round((root.width - width) / 2)
            y: chipsBlock.y + Math.max(root.px(68), chipsBlock.height) + root.px(64)
            width: field.implicitWidth
            height: field.implicitHeight

            PasswordField {
                id: field
                state: root.state
                s: root.s
            }
        }
        Block {
            id: userBlock
            delay: 320
            fromY: 12
            x: Math.round((root.width - width) / 2)
            y: fieldBlock.y + fieldBlock.height + root.px(14)
            width: userText.implicitWidth
            height: userText.implicitHeight

            Ink {
                id: userText
                text: Quickshell.env("USER") ?? ""
                size: root.px(13)
                color: Scheme.fgSurfaceVariant
                opacity: root.typing ? 0.45 : 1
            }
        }

        // ---- actions, centred on the bottom edge ---------------------------------------------
        Block {
            id: glyphBlock
            delay: 360
            fromY: 30
            x: Math.round((root.width - width) / 2)
            y: root.height - root.px(48) - height
            width: glyphRow.implicitWidth
            height: glyphRow.implicitHeight

            Row {
                id: glyphRow
                spacing: root.px(22)
                opacity: root.idle ? 0 : root.typing ? 0.35 : 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.d(200)
                    }
                }

                Glyph {
                    visible: root.state.fprintAvailable
                    icon: "fingerprint"
                    label: "touch sensor"
                    ringColor: Scheme.archIce
                    pulse: root.state.fprintWaiting
                    pulseT: root.t
                    size: root.px(46)
                    iconSize: root.px(21)
                    scaleF: root.s
                    onHotChanged: root.glyphHover = hot
                }
                Glyph {
                    icon: "bedtime"
                    label: "sleep"
                    accent: Scheme.glyphSleep
                    size: root.px(46)
                    iconSize: root.px(21)
                    scaleF: root.s
                    onHotChanged: root.glyphHover = hot
                    onActivated: Quickshell.execDetached(["systemctl", "suspend"])
                }
                Glyph {
                    icon: "logout"
                    label: "log out"
                    accent: Scheme.glyphLogout
                    size: root.px(46)
                    iconSize: root.px(21)
                    scaleF: root.s
                    onHotChanged: root.glyphHover = hot
                    onActivated: Quickshell.execDetached(Config.logoutCommand)
                }
                Glyph {
                    icon: "cached"
                    label: "reboot"
                    accent: Scheme.glyphReboot
                    hold: true
                    size: root.px(46)
                    iconSize: root.px(21)
                    scaleF: root.s
                    onHotChanged: root.glyphHover = hot
                    onActivated: Quickshell.execDetached(["systemctl", "reboot"])
                }
                Glyph {
                    icon: "power_settings_new"
                    label: "power off"
                    accent: Scheme.glyphPower
                    hold: true
                    size: root.px(46)
                    iconSize: root.px(21)
                    scaleF: root.s
                    onHotChanged: root.glyphHover = hot
                    onActivated: Quickshell.execDetached(["systemctl", "poweroff"])
                }
            }
        }
    }

    // ---- sequences -------------------------------------------------------------------
    function playOpen(): void {
        for (const b of [timeBlock, dayBlock, chipsBlock, userBlock, fieldBlock, glyphBlock])
            b.play();
    }

    // unlock: one quick dissolve. The clock and capsules fade first and the dimmed wallpaper
    // melts into the desktop underneath; the lock is released Theme.unlock ms after success.
    ParallelAnimation {
        id: closeAnim

        NumberAnimation {
            target: content
            property: "opacity"
            to: 0
            duration: Theme.unlock * 0.6
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: content
            property: "scale"
            to: 1.02
            duration: Theme.unlock
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: backdrop
            property: "opacity"
            to: 0
            duration: Theme.unlock
            easing.type: Easing.InOutSine
        }
    }
}
