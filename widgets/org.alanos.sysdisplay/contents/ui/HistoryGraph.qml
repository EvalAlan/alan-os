import QtQuick
import QtQuick.Shapes

// A scrolling history graph: a smooth line with a glow, an optional fade-down fill, faint
// gridlines, a glowing dot on the newest value and an optional label, drawn on the GPU.
// values: numbers, newest last. maxValue 0 = scale to the largest value shown.
Item {
    id: graph
    property var values: []
    property real maxValue: 100
    property color color: "#1fc9b3"
    property bool filled: true
    property real lineWidth: 1.6
    property bool glow: true
    property int gridLines: 0           // faint horizontal lines dividing the height (3 = quarters)
    property color gridColor: "#0fffffff"
    property bool dot: true             // a dot on the newest value, so a flat line still reads as live
    property string label: ""           // small text in the top right corner ("peak 12%")
    property color labelColor: "#94a3b8"
    property string labelFont: ""
    property real labelSize: 11

    readonly property real peak: {
        if (maxValue > 0) return maxValue;
        const m = values.length ? Math.max.apply(null, values) * 1.15 : 0;
        return m > 0 ? m : 1;
    }
    readonly property var points: {
        const v = values, n = v.length, out = [];
        if (n < 2) return out;
        const pad = Math.max(lineWidth, dot ? lineWidth * 2.2 : 0);
        const step = (width - (dot ? pad : 0)) / (n - 1), h = height;
        for (let i = 0; i < n; i++)
            out.push(Qt.point(i * step, h - pad - Math.max(0, Math.min(1, v[i] / peak)) * (h - 2 * pad)));
        return out;
    }
    // The line as an SVG path of cubic curves through every point. The slopes are limited
    // (Fritsch–Carlson) so the curve never overshoots: it can't dip below zero or above a peak.
    readonly property string line: {
        const p = points, n = p.length;
        if (n < 2) return "";
        const d = [], m = [];
        for (let i = 0; i < n - 1; i++) d.push((p[i + 1].y - p[i].y) / (p[i + 1].x - p[i].x));
        m.push(d[0]);
        for (let i = 1; i < n - 1; i++) m.push(d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2);
        m.push(d[n - 2]);
        for (let i = 0; i < n - 1; i++) {
            if (d[i] === 0) { m[i] = 0; m[i + 1] = 0; continue; }
            const a = m[i] / d[i], b = m[i + 1] / d[i], s = a * a + b * b;
            if (s > 9) { const t = 3 / Math.sqrt(s); m[i] = t * a * d[i]; m[i + 1] = t * b * d[i]; }
        }
        const f = x => x.toFixed(1);
        let out = "M " + f(p[0].x) + " " + f(p[0].y);
        for (let i = 0; i < n - 1; i++) {
            const h = (p[i + 1].x - p[i].x) / 3;
            out += " C " + f(p[i].x + h) + " " + f(p[i].y + m[i] * h) + " " + f(p[i + 1].x - h) + " " + f(p[i + 1].y - m[i + 1] * h) + " " + f(p[i + 1].x) + " " + f(p[i + 1].y);
        }
        return out;
    }
    readonly property point last: points.length ? points[points.length - 1] : Qt.point(0, 0)

    Repeater {
        model: graph.gridLines
        delegate: Rectangle {
            required property int index
            width: graph.width; height: 1
            y: Math.round(graph.height * (index + 1) / (graph.gridLines + 1))
            color: graph.gridColor
        }
    }

    Item {
        anchors.fill: parent
        layer.enabled: graph.glow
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
                PathSvg { path: graph.line ? graph.line + " L " + graph.last.x.toFixed(1) + " " + graph.height + " L 0 " + graph.height + " Z" : "" }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: graph.color
                strokeWidth: graph.lineWidth
                joinStyle: ShapePath.RoundJoin
                capStyle: ShapePath.RoundCap
                PathSvg { path: graph.line }
            }
        }
        Rectangle {
            visible: graph.dot && graph.points.length > 1
            width: graph.lineWidth * 3.2; height: width; radius: width / 2
            x: graph.last.x - width / 2; y: graph.last.y - height / 2
            color: graph.color
        }
    }

    Text {
        visible: graph.label !== ""
        anchors { top: parent.top; right: parent.right; rightMargin: graph.dot ? graph.lineWidth * 3 : 0 }
        text: graph.label
        color: graph.labelColor
        font.family: graph.labelFont
        font.pixelSize: graph.labelSize
    }
}
