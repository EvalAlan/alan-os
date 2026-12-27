import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// Each style lists as many top processes as it has room for: whole rows only, and more of them
// when the screen has no dock to leave room for. Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1080
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data }
    UI.InstrumentPanel { id: panel; sys: data; pal: pal; anchors.fill: parent }
    UI.FloatingPanel { id: bare; sys: data; pal: pal; anchors.fill: parent }
    UI.GlassColumn { id: column; sys: data; pal: pal; anchors.fill: parent }
    function list(it) {
        if (it.rows !== undefined && it.fontSize !== undefined) return it;
        for (const c of it.children) { const f = list(c); if (f) return f; }
        return null;
    }
    function shown(l) { return l.children.filter(c => c.modelData !== undefined); }
    property var before: ({})
    function check(dock) {
        for (const [name, s, least] of [["panel", panel, dock ? 6 : 8], ["floating panel", bare, dock ? 6 : 8], ["column", column, 5]]) {
            const l = list(s), rows = shown(l), label = name + (dock ? " with a dock" : " at full height");
            ok(label + " lists " + least + " or more", rows.length >= least, rows.length + " rows in " + Math.round(l.height));
            ok(label + " cuts no row off", rows.every(r => r.y + r.height <= l.height + 0.5));
            if (dock) before[name] = rows.length;
            else ok(name + " lists more at full height", rows.length > before[name], before[name] + " then " + rows.length);
        }
    }
    Timer { interval: 400; running: true; onTriggered: { root.check(true); panel.dockSpace = bare.dockSpace = column.dockSpace = false; after.start(); } }
    Timer { id: after; interval: 400; onTriggered: { root.check(false); Qt.quit(); } }
}
