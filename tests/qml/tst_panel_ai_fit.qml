import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// The Instrument panel's GPU tile keeps a local model's speed inside it, beside a hot GPU,
// whatever the width. Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data; busy: true; ai: true; aiRate: 188; gpuTemp: 99 }
    function find(it, test) {
        if (test(it)) return it;
        for (const c of it.children) { const f = find(c, test); if (f) return f; }
        return null;
    }
    property var widths: [1920, 1600, 1366, 1200]
    property var panel: null
    Timer {
        id: step
        interval: 300; running: true; repeat: true
        onTriggered: {
            if (root.panel) {
                const s = root.panel, w = root.widths[0];
                const unit = find(s, it => it.text === "tok/s" && it.visible);
                let tile = unit; while (tile && tile.captureRect === undefined) tile = tile.parent;
                const right = unit && tile ? unit.mapToItem(tile, unit.contentWidth, 0).x : NaN;
                ok("model speed fits the GPU tile at " + w, right <= tile.width - 1.1 * s.u + 1, Math.round(right) + " of " + (tile ? Math.round(tile.width) : "?"));
                s.destroy(); root.panel = null; root.widths = root.widths.slice(1);
            }
            if (!root.widths.length) { Qt.quit(); return; }
            const w = root.widths[0];
            root.panel = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/InstrumentPanel.qml").createObject(root, { sys: data, pal: pal, width: w, height: Math.round(w * 1050 / 1920) });
        }
    }
}
