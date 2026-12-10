// Row: icon · text [· right], a pill. Selected = raised chip with brighter, heavier text.
import QtQuick
import qs
import qs.components

Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property string trailing: ""
    property bool selected: false
    property bool enabled: true

    signal clicked

    readonly property bool hot: hh.hovered && enabled

    width: parent.width
    implicitHeight: 34
    radius: height / 2
    color: selected ? Scheme.chipHi : hot ? Scheme.chip : "transparent"

    Behavior on color {
        ColorAnimation {
            duration: Theme.popout
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        x: 12
        spacing: 10

        Icon {
            visible: root.icon !== ""
            text: root.icon
            color: root.selected ? Scheme.fgSurface : Scheme.fgSurfaceVariant
            anchors.verticalCenter: parent.verticalCenter
        }
        Ink {
            text: root.text
            size: 13
            font.weight: root.selected ? 600 : 400
            color: root.selected || root.hot ? Scheme.fgSurface : Scheme.fgSurfaceVariant
            width: Math.min(implicitWidth, root.width - 24 - (root.icon ? 26 : 0) - (rightText.visible ? rightText.implicitWidth + 10 : 0))
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Ink {
        id: rightText
        visible: root.trailing !== ""
        mono: true
        text: root.trailing
        size: 12
        color: Scheme.fgSurfaceVariant
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
    }

    HoverHandler {
        id: hh
    }
    TapHandler {
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
