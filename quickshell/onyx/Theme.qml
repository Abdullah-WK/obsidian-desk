pragma Singleton
// Design tokens (§2): type, space, radius, motion. d(ms) is 0 under Config.reducedMotion.
import QtQuick
import Quickshell
import qs

Singleton {
    id: root

    // Type
    readonly property string ui: "Inter"
    readonly property string display: "Inter Display"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property string icons: "Material Symbols Rounded"

    // Space (base 4)
    readonly property int s1: 4
    readonly property int s2: 6
    readonly property int s3: 10
    readonly property int s4: 14
    readonly property int s5: 18
    readonly property int s6: 24

    // Radius
    readonly property int rChip: 8
    readonly property int rItem: 12
    readonly property int rPanel: 22
    readonly property int rWindow: 22
    readonly property int rFrame: 12
    readonly property int rScreen: 16   // rounded screen corners (corners/Corners.qml)

    // Deck geometry: three capsules on the bottom edge. deckZone is the strip reserved for them
    // (2 px above + 42 px capsule + 10 px to the screen edge); popouts open upward from it.
    readonly property int deckHeight: 42
    readonly property int deckMargin: 10
    readonly property int deckZone: 54
    readonly property int deckPad: 6
    readonly property int barHeight: deckZone
    readonly property int barPadding: deckMargin
    readonly property int itemHeight: 30
    readonly property int itemPadding: 9
    readonly property int itemGap: 2
    readonly property int iconSize: 16
    readonly property real barText: 12
    readonly property real barLabel: 11
    readonly property int popoutGap: 10
    readonly property int popoutMinWidth: 240
    readonly property int popoutPadding: 16
    readonly property int popoutSpace: 540
    readonly property int hideOffset: deckZone + 6

    // Curves: standard (.2,0,0,1), decel (0,0,0,1), accel (.3,0,1,1). No springs.
    readonly property var standard: [0.2, 0, 0, 1, 1, 1]
    readonly property var decel: [0, 0, 0, 1, 1, 1]
    readonly property var accel: [0.3, 0, 1, 1, 1, 1]

    // Durations
    function d(ms: int): int {
        return Config.reducedMotion ? 0 : ms;
    }
    readonly property int barReveal: d(160)
    readonly property int popout: d(120)
    readonly property int popoutDelay: 120
    readonly property int morph: d(160)
    readonly property int ring: d(340)
    readonly property int lift: d(220)
    readonly property int colour: d(180)
    readonly property int hold: d(600)
    readonly property int dot: d(200)
    readonly property int shake: d(300)
    readonly property int hoverGrace: 300
    // lock: from a correct password to the session lock being released (the surface dissolves)
    readonly property int unlock: d(280)
}
