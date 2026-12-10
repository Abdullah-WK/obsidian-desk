// Popout title row: label (Inter 600 13, first letter capitalised) · quiet value on the right,
// or a switch.
import QtQuick
import qs
import qs.components

Item {
    id: root

    property string label: ""
    property string value: ""
    property bool showSwitch: false
    property bool checked: false

    signal toggled

    implicitHeight: 26
    width: parent.width

    Ink {
        text: root.label.charAt(0).toUpperCase() + root.label.slice(1)
        size: 13.5
        font.weight: 600
        color: Scheme.fgSurface
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -3
    }
    Ink {
        mono: true
        text: root.value
        size: 12
        color: Scheme.fgSurfaceVariant
        anchors.right: sw.visible ? sw.left : parent.right
        anchors.rightMargin: sw.visible ? 10 : 0
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -3
    }
    PopSwitch {
        id: sw
        visible: root.showSwitch
        checked: root.checked
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -3
        onToggled: root.toggled()
    }
}
