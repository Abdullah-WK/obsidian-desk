// The iridescent sweep as a thin ring around a rounded rectangle (focus mark for glass sheets).
// Static geometry: one gradient-filled path with the inside cut out (odd-even), no effects.
import QtQuick
import QtQuick.Shapes

Shape {
    id: root

    property real radius: height / 2
    property real thickness: 1.5

    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillGradient: LinearGradient {
            x1: 0
            y1: 0
            x2: root.width
            y2: root.height * 0.35
            GradientStop {
                position: 0
                color: "#8cd4e2"
            }
            GradientStop {
                position: 0.38
                color: "#9b8ce2"
            }
            GradientStop {
                position: 0.7
                color: "#e28cd4"
            }
            GradientStop {
                position: 1
                color: "#e2c58c"
            }
        }

        PathRectangle {
            x: 0
            y: 0
            width: root.width
            height: root.height
            radius: root.radius
        }
        PathRectangle {
            x: root.thickness
            y: root.thickness
            width: root.width - root.thickness * 2
            height: root.height - root.thickness * 2
            radius: Math.max(0, root.radius - root.thickness)
        }
    }
}
