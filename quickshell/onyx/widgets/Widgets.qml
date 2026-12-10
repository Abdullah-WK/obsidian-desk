pragma ComponentBehavior: Bound
// The desktop as a poster: the time set large (150 px) in the top-left corner with the day and date
// under it, then one column of glass pieces: a row of chips (cpu, memory, temperature), a
// now-playing card and a compact pacman updates card, all the same width. Layer "bottom": under every window, above the wallpaper. Hidden in game mode.
//
// Two windows per screen: the poster (type + a soft dark wash so it reads on bright wallpapers;
// click-through, not blurred) and the column of chips and cards (small, blurred by the
// onyx-chips layer rule).
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs
import qs.components
import qs.services

Scope {
    id: root

    required property ShellScreen screen

    readonly property bool shown: Config.widgetsEnabled && !GameMode.enabled
    readonly property int left: 66

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ── poster ─────────────────────────────────────────────────────────────────────────
    PanelWindow {
        screen: root.screen
        visible: root.shown && Config.widgetClock
        anchors {
            top: true
            left: true
        }
        implicitWidth: 800
        implicitHeight: 560
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "onyx-widgets"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        // dark wash from the corner: a radial gradient squashed into an ellipse
        Shape {
            width: 800
            height: 800
            transform: Scale {
                yScale: 560 / 800
            }

            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: 0
                    centerY: 0
                    focalX: 0
                    focalY: 0
                    centerRadius: 800
                    GradientStop {
                        position: 0
                        color: Qt.rgba(0, 0, 0, 0.84)
                    }
                    GradientStop {
                        position: 0.55
                        color: Qt.rgba(0, 0, 0, 0.56)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.rgba(0, 0, 0, 0)
                    }
                }
                PathRectangle {
                    width: 800
                    height: 800
                }
            }
        }

        Text {
            x: 60
            y: 30
            text: Qt.formatTime(clock.date, "HH:mm")
            font.family: Theme.display
            font.pixelSize: 150
            font.weight: 800
            font.letterSpacing: -8
            font.features: ({ "tnum": 1 })
            color: Scheme.fgSurface
        }
        Column {
            x: root.left
            y: 198
            spacing: -3

            Text {
                text: Qt.formatDate(clock.date, "dddd")
                font.family: Theme.display
                font.pixelSize: 36
                font.weight: 300
                font.letterSpacing: -0.7
                color: Scheme.fgSurface
            }
            Text {
                text: Qt.formatDate(clock.date, "d MMMM")
                font.family: Theme.display
                font.pixelSize: 36
                font.weight: 300
                font.letterSpacing: -0.7
                color: "#c9c6c1"
            }
        }
    }

    // ── chips + now playing ────────────────────────────────────────────────────────────
    PanelWindow {
        id: chipsWin

        readonly property MprisPlayer player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
        readonly property bool live: root.shown && Config.widgetVitals
        onLiveChanged: SysStats.slow += live ? 1 : -1
        Component.onCompleted: if (live) SysStats.slow++
        Component.onDestruction: if (live) SysStats.slow--

        screen: root.screen
        visible: root.shown && (Config.widgetVitals || Config.widgetUpdates || (Config.widgetMedia && player !== null))

        readonly property var shownNames: Updates.names.slice(0, 3)
        readonly property int extra: Math.max(0, Updates.count - shownNames.length)
        // every card in the column is as wide as the chip row
        readonly property real colW: Math.max(292, chips.width)
        anchors {
            top: true
            left: true
        }
        margins {
            top: Config.widgetClock ? 306 : 84
            left: root.left
        }
        implicitWidth: Math.max(1, col.implicitWidth)
        implicitHeight: Math.max(1, col.implicitHeight)
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "onyx-chips"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        // click-through except the now-playing card and the updates card
        mask: Region {
            regions: [
                Region {
                    item: now.visible ? now : null
                },
                Region {
                    item: upd.visible ? upd : null
                }
            ]
        }

        component Chip: Glass {
            id: chip
            property string value: ""
            property string label: ""
            property bool hot: false

            width: Math.max(92, body.implicitWidth + 40)
            height: 68
            radius: 20

            Column {
                id: body
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: -1

                Ink {
                    text: chip.value
                    size: 24
                    font.family: Theme.display
                    font.weight: 600
                    font.features: ({ "tnum": 1 })
                    tracking: -0.01
                    color: chip.hot ? Scheme.error : Scheme.fgSurface
                }
                Ink {
                    text: chip.label
                    size: 13
                    color: Scheme.fgSurfaceVariant
                }
            }
        }

        Column {
            id: col
            spacing: 10

            Row {
                id: chips
                spacing: 8

                Chip {
                    visible: Config.widgetVitals
                    value: Math.round(SysStats.cpu * 100) + "%"
                    label: "cpu"
                    hot: SysStats.cpu > 0.85
                }
                Chip {
                    visible: Config.widgetVitals
                    value: SysStats.memUsed.toFixed(1) + "G"
                    label: "memory"
                    hot: SysStats.mem > 0.85
                }
                Chip {
                    visible: Config.widgetVitals
                    value: Math.round(SysStats.temp) + "°"
                    label: "temp"
                    hot: SysStats.temp > 85
                }
            }

            Glass {
                id: now

                visible: Config.widgetMedia && chipsWin.player !== null
                width: chipsWin.colW
                height: 84
                radius: 24
                color: nowHover.hovered ? Scheme.glassStrong : Scheme.glassFill

                Rectangle {
                    id: cover
                    x: 12
                    y: 12
                    width: 44
                    height: 44
                    radius: 12
                    color: Scheme.chip
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: chipsWin.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 88
                        sourceSize.height: 88
                    }
                    Icon {
                        anchors.centerIn: parent
                        visible: !(chipsWin.player?.trackArtUrl)
                        text: "music_note"
                        size: 20
                    }
                }
                Ink {
                    x: 70
                    y: 14
                    width: parent.width - 70 - 46
                    text: chipsWin.player?.trackTitle || "Untitled"
                    size: 14.5
                    font.weight: 600
                }
                Ink {
                    x: 70
                    y: 35
                    width: parent.width - 70 - 46
                    text: chipsWin.player?.trackArtist || ""
                    size: 13
                    color: Scheme.fgSurfaceVariant
                }
                Icon {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    y: 22
                    text: chipsWin.player?.isPlaying ? "pause" : "play_arrow"
                    size: 22
                    fill: 1
                    color: Scheme.fgSurface
                }
                // progress: track + iridescent fill (updated when the track or state changes, not per frame)
                Rectangle {
                    x: 14
                    y: parent.height - 16
                    width: parent.width - 28
                    height: 4
                    radius: 2
                    color: Scheme.chipHi

                    Rectangle {
                        readonly property real frac: chipsWin.player && chipsWin.player.length > 0 ? Math.max(0, Math.min(1, chipsWin.player.position / chipsWin.player.length)) : 0
                        width: Math.round(parent.width * frac)
                        height: parent.height
                        radius: 2
                        gradient: Sweep {}
                    }
                }

                // MPRIS position is not pushed by players; refresh it every 5 s while playing
                Timer {
                    interval: 5000
                    repeat: true
                    running: now.visible && (chipsWin.player?.isPlaying ?? false)
                    onTriggered: chipsWin.player?.positionChanged()
                }
                HoverHandler {
                    id: nowHover
                }
                TapHandler {
                    onTapped: chipsWin.player?.togglePlaying()
                }
            }
            // pacman updates, compact: count + state on the left, round actions on the right,
            // package names underneath
            Glass {
                id: upd

                visible: Config.widgetUpdates
                width: chipsWin.colW
                height: updBody.implicitHeight + 24
                radius: 22

                component Orb: Rectangle {
                    id: orb
                    property string icon: ""
                    property bool primary: false
                    signal clicked

                    width: 34
                    height: 34
                    radius: 17
                    color: primary ? (orbHover.hovered ? "#ffffff" : Scheme.fgSurface) : orbHover.hovered ? Scheme.chipHi : Scheme.chip

                    Icon {
                        anchors.centerIn: parent
                        text: orb.icon
                        size: 18
                        weight: 500
                        color: orb.primary ? Scheme.fgPrimary : Scheme.fgSurface
                    }
                    HoverHandler {
                        id: orbHover
                    }
                    TapHandler {
                        onTapped: orb.clicked()
                    }
                }

                Column {
                    id: updBody
                    x: 16
                    y: 12
                    width: parent.width - 28
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 40

                        Row {
                            spacing: 12
                            anchors.verticalCenter: parent.verticalCenter

                            ArchGlyph {
                                size: 18
                                iridescent: true
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Ink {
                                visible: Updates.count > 0
                                text: Updates.count
                                size: 26
                                font.family: Theme.display
                                font.weight: 700
                                font.features: ({ "tnum": 1 })
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Column {
                                spacing: -1
                                anchors.verticalCenter: parent.verticalCenter

                                Ink {
                                    text: Updates.count > 0 ? (Updates.count === 1 ? "update ready" : "updates ready") : Updates.count === 0 ? "Up to date" : "Not checked yet"
                                    size: 13.5
                                    font.weight: 500
                                }
                                Ink {
                                    text: Updates.busy ? "checking…" : Updates.checkedAt ? "checked " + Updates.checkedAt : "pacman"
                                    size: 12
                                    color: Scheme.fgSurfaceVariant
                                }
                            }
                        }
                        Row {
                            spacing: 6
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter

                            Orb {
                                icon: "refresh"
                                onClicked: Updates.refresh()
                            }
                            Orb {
                                visible: Updates.count > 0
                                primary: true
                                icon: "download"
                                onClicked: Updates.open()
                            }
                        }
                    }

                    Flow {
                        visible: Updates.count > 0
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: chipsWin.shownNames

                            Rectangle {
                                id: pkg
                                required property string modelData
                                width: Math.min(pkgText.implicitWidth + 20, updBody.width)
                                height: 24
                                radius: 12
                                color: Scheme.chip

                                Ink {
                                    id: pkgText
                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width - 20)
                                    text: pkg.modelData
                                    size: 12
                                    color: Scheme.secondary
                                }
                            }
                        }
                        Rectangle {
                            visible: chipsWin.extra > 0
                            width: moreText.implicitWidth + 20
                            height: 24
                            radius: 12
                            color: "transparent"
                            border.width: 1
                            border.color: Scheme.hair

                            Ink {
                                id: moreText
                                anchors.centerIn: parent
                                text: "+" + chipsWin.extra + " more"
                                size: 12
                                color: Scheme.fgSurfaceVariant
                            }
                        }
                    }
                }
            }
        }
    }
}
