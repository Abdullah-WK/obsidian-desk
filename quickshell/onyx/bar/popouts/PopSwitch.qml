// 36 × 20 switch: a quiet chip track that fills with the iridescent sweep when on; 14 px knob.
import QtQuick
import qs
import qs.components

Rectangle {
    id: root

    property bool checked: false
    signal toggled

    width: 36
    height: 20
    radius: 10
    color: Scheme.chipHi
    gradient: checked ? sweep : null

    Sweep {
        id: sweep
    }

    Rectangle {
        x: root.checked ? root.width - width - 3 : 3
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        color: root.checked ? Scheme.fgPrimary : Scheme.fgSurfaceVariant

        Behavior on x {
            NumberAnimation {
                duration: Theme.colour
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.standard
            }
        }
    }

    TapHandler {
        onTapped: root.toggled()
    }
}
