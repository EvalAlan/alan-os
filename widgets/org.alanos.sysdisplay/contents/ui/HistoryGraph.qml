import QtQuick

// A scrolling history graph: line with a glow and an optional fade-down fill.
// values: numbers, newest last. maxValue 0 = scale to the largest value shown.
Item {
    id: graph
    property var values: []
    property real maxValue: 100
    property color color: "#1fc9b3"
    property bool filled: true
    property real lineWidth: 1.6
    property bool glow: true

    layer.enabled: glow
    layer.effect: Glow { color: graph.color }

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d"), w = width, h = height, v = graph.values;
            ctx.reset();
            if (!v || v.length < 2) return;
            let top = graph.maxValue;
            if (top <= 0) { top = Math.max.apply(null, v) * 1.15; if (top <= 0) top = 1; }
            const step = w / Math.max(1, v.length - 1), pad = graph.lineWidth;
            const y = x => h - pad - Math.max(0, Math.min(1, x / top)) * (h - 2 * pad);
            ctx.beginPath();
            ctx.moveTo(0, y(v[0]));
            for (let i = 1; i < v.length; i++) ctx.lineTo(i * step, y(v[i]));
            if (graph.filled) {
                ctx.save();
                ctx.lineTo((v.length - 1) * step, h); ctx.lineTo(0, h); ctx.closePath();
                const g = ctx.createLinearGradient(0, 0, 0, h);
                g.addColorStop(0, Qt.rgba(graph.color.r, graph.color.g, graph.color.b, 0.42));
                g.addColorStop(1, Qt.rgba(graph.color.r, graph.color.g, graph.color.b, 0));
                ctx.fillStyle = g; ctx.fill();
                ctx.restore();
                ctx.beginPath();
                ctx.moveTo(0, y(v[0]));
                for (let i = 1; i < v.length; i++) ctx.lineTo(i * step, y(v[i]));
            }
            ctx.lineWidth = graph.lineWidth; ctx.lineJoin = "round";
            ctx.strokeStyle = graph.color; ctx.stroke();
        }
    }
    onValuesChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()
}
