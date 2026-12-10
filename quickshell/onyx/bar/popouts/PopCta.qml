// Footer line of a popout. Clickable: a full-width pill button. Otherwise: one quiet line of text.
import QtQuick
import qs
import qs.components

Item {
    id: root

    property string text: ""
    property bool clickable: false

    signal clicked

    width: parent.width
    implicitHeight: clickable ? 32 : 18

    Rectangle {
        visible: root.clickable
        anchors.fill: parent
        radius: height / 2
        color: hh.hovered ? Scheme.chipHi : Scheme.chip

        Behavior on color {
            ColorAnimation {
                duration: Theme.popout
            }
        }
    }
    Ink {
        text: root.text.charAt(0).toUpperCase() + root.text.slice(1)
        size: 12
        font.weight: root.clickable ? 500 : 400
        color: root.clickable ? Scheme.fgSurface : Scheme.fgSurfaceVariant
        horizontalAlignment: root.clickable ? Text.AlignHCenter : Text.AlignLeft
        anchors.verticalCenter: parent.verticalCenter
        x: root.clickable ? 12 : 0
        width: parent.width - (root.clickable ? 24 : 0)
    }
    HoverHandler {
        id: hh
        enabled: root.clickable
    }
    TapHandler {
        enabled: root.clickable
        onTapped: root.clicked()
    }
}
