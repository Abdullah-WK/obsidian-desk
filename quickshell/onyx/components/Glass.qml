// A black-glass surface: translucent fill + 1 px light edge. The blur behind it comes from
// Hyprland's layer rule for the window's namespace (see hypr/obsidian.lua), not from QML.
import QtQuick
import qs

Rectangle {
    property bool strong: false

    radius: height / 2
    color: strong ? Scheme.glassStrong : Scheme.glassFill
    border.width: 1
    border.color: Scheme.hair
}
