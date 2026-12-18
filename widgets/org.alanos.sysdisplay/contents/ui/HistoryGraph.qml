import QtQuick
import QtQuick.Shapes

// A scrolling history graph: line with a glow and an optional fade-down fill, drawn on the GPU.
// values: numbers, newest last. maxValue 0 = scale to the largest value shown.
Item {
    id: graph
    property var values: []
    property real maxValue: 100
    property color color: "#1fc9b3"
    property bool filled: true
    property real lineWidth: 1.6
    property bool glow: true

    readonly property real peak: {
        if (maxValue > 0) return maxValue;
        const m = values.length ? Math.max.apply(null, values) * 1.15 : 0;
        return m > 0 ? m : 1;
    }
    readonly property var points: {
        const v = values, n = v.length, out = [];
        if (n < 2) return out;
        const step = width / (n - 1), pad = lineWidth, h = height;
        for (let i = 0; i < n; i++)
            out.push(Qt.point(i * step, h - pad - Math.max(0, Math.min(1, v[i] / peak)) * (h - 2 * pad)));
        return out;
    }

    layer.enabled: glow
    layer.effect: Glow { color: graph.color }

    Shape {
        anchors.fill: parent
        visible: graph.points.length > 1
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: graph.height
                GradientStop { position: 0; color: Qt.rgba(graph.color.r, graph.color.g, graph.color.b, graph.filled ? 0.42 : 0) }
                GradientStop { position: 1; color: Qt.rgba(graph.color.r, graph.color.g, graph.color.b, 0) }
            }
            startX: 0; startY: graph.height
            PathPolyline { path: graph.points }
            PathLine { x: graph.width; y: graph.height }
            PathLine { x: 0; y: graph.height }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: graph.color
            strokeWidth: graph.lineWidth
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap
            PathPolyline { path: graph.points }
        }
    }
}
