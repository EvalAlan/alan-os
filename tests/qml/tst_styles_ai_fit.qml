import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// Every style shows all of a local model's details (name, state, quantization, context) with nothing
// cut off or running out of its tile, and the rest of the style still fits. Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data; busy: true; ai: true; aiRate: 188; aiLastRate: 188; gpuTemp: 99; aiQuant: "Q4_K - Medium"; aiContext: 120000; aiContextSize: 131072 }
    UI.GlassColumn { id: column; sys: data; pal: pal; anchors.fill: parent }
    UI.FloatingType { id: floating; sys: data; pal: pal; anchors.fill: parent }
    UI.InstrumentPanel { id: panel; sys: data; pal: pal; anchors.fill: parent }
    function all(it, test, out) {
        out = out || [];
        if (!it.visible) return out;
        if (test(it)) out.push(it);
        for (const c of it.children) all(c, test, out);
        return out;
    }
    // where an item's text may run to: its tile's padding, or the edge of Floating type's block
    function limit(style, it) {
        if (style === floating) return style.width - 3 * style.u;
        let t = it; while (t && t.captureRect === undefined) t = t.parent;
        return t ? t.mapToItem(style, t.width, 0).x - (style === panel ? 1.1 : 1.6) * style.u : NaN;
    }
    property var cases: [["qwen3-30b-a3b-2507", "generating", "writing"], ["gpt-oss-20b-neo-uncensored", "idle", "idle · last run"],
                         ["qwen3.8-27b-abliterated", "reading", "reading prompt"]]
    function set() { data.aiModel = cases[0][0]; data.aiState = cases[0][1]; }
    Component.onCompleted: set()
    Timer {
        interval: 300; running: true; repeat: true
        onTriggered: {
            const [name, , state] = root.cases[0];
            for (const [label, style] of [["column", column], ["floating", floating], ["panel", panel]]) {
                const t = root.all(style, it => typeof it.text === "string" && it.text !== "");
                for (const want of [name, state, "Q4_K - Medium", "117k / 128k"]) {
                    const it = t.find(x => x.text.includes(want));
                    const end = it ? it.mapToItem(style, it.contentWidth, 0).x : NaN;
                    ok(label + ", " + name + ": shows all of \"" + want + "\"", it && !it.truncated && it.width >= it.implicitWidth - 1 && end <= root.limit(style, it) + 1,
                       it ? Math.round(it.width) + " of " + Math.round(it.implicitWidth) + ", ends " + Math.round(end) + " of " + Math.round(root.limit(style, it)) : "missing");
                }
                const low = Math.max.apply(null, t.map(x => x.mapToItem(style, 0, x.height).y));
                ok(label + ", " + name + ": stays on the screen", low <= style.height, Math.round(low) + " of " + style.height);
            }
            const list = root.all(column, it => it.rows !== undefined && it.fontSize !== undefined)[0];
            const rows = Math.floor(list.height / (list.fontSize * 1.75));
            ok("column, " + name + ": still lists processes", rows >= 2, rows + " rows in " + list.height);
            root.cases = root.cases.slice(1);
            if (root.cases.length) root.set(); else Qt.quit();
        }
    }
}
