pragma ComponentBehavior: Bound
// key/value list, Inter 12.5: keys quiet (first letter capitalised), values bright, right-aligned.
import QtQuick
import qs
import qs.components

Column {
    id: root

    property var rows: []   // [[key, value], ...]
    property int keyWidth: 90

    width: parent.width
    spacing: 4

    Repeater {
        model: root.rows

        Item {
            id: row
            required property var modelData
            width: root.width
            implicitHeight: 20

            Ink {
                mono: true
                text: String(row.modelData[0]).charAt(0).toUpperCase() + String(row.modelData[0]).slice(1)
                size: 12.5
                color: Scheme.fgSurfaceVariant
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }
            Ink {
                mono: true
                text: row.modelData[1]
                size: 12.5
                font.weight: 500
                color: Scheme.fgSurface
                horizontalAlignment: Text.AlignRight
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, root.width - root.keyWidth)
            }
        }
    }
}
