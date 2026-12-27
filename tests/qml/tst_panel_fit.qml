import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// The Instrument panel's header strip keeps everything inside its tile, whatever the width:
// the longest status ("all temps normal"), the weather, a long condition and town.
// Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data }
    function find(it, test) {
        if (test(it)) return it;
        for (const c of it.children) { const f = find(c, test); if (f) return f; }
        return null;
    }
    Component.onCompleted: {
        data.temps = data.temps.map(t => Object.assign({}, t, { value: 35 }));
        // long uptime and load stand in for the wider monospace font a real desktop uses (Hack)
        data.uptime = 123 * 86400 + 23 * 3600; data.loadAverage = 12.34; data.loadAverage5 = 11.22; data.loadAverage15 = 10.11;
        data.kernel = "7.3.9-2-cachyos-lts-custom-build";
        data.weather = Object.assign({}, data.weather, { condition: "light rain showers and drizzle", wind: "23 mph WNW", place: "Llanfairpwllgwyngyll-gogerychwyrn" });
        for (const style of ["InstrumentPanel", "FloatingPanel"]) for (const w of [1920, 1600, 1366, 1200]) {
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/" + style + ".qml").createObject(root, { sys: data, pal: pal, width: w, height: Math.round(w * 1050 / 1920) });
            s.forceLayout && s.forceLayout();
            const tile = find(s, it => it.captureRect !== undefined && it.visible);
            const status = find(tile, it => typeof it.text === "string" && /temps/.test(it.text));
            const right = status ? status.mapToItem(tile, Math.max(status.width, status.contentWidth), 0).x : NaN;
            // the row's own right margin is 1.4u; the status must end inside it
            ok("status fits the header at " + w + " (" + style + ")", status && right <= tile.width - 1.4 * s.u + 1, (status ? status.text : "none") + " ends at " + Math.round(right) + " of " + Math.round(tile.width));
            // the OS and kernel line is the part that gives way, trailing off instead of overlapping
            const host = find(tile, it => typeof it.text === "string" && /kernel/.test(it.text));
            const sep = find(tile, it => it instanceof Rectangle && it.width === 1 && it.visible);
            ok("host line stays clear of the weather at " + w + " (" + style + ")", host && sep && host.mapToItem(tile, Math.max(host.width, host.contentWidth), 0).x <= sep.mapToItem(tile, 0, 0).x, host ? host.text : "none");
            // with the dock on another screen the tiles run down to the same margin as the sides
            const lowest = () => { s.forceLayout && s.forceLayout(); return Math.max.apply(null, s.children.filter(c => c.columns === 4).map(c => c.y + c.height)); };
            const withDock = lowest(); s.dockSpace = false;
            ok("full height without a dock at " + w + " (" + style + ")", Math.abs(s.height - withDock - 6.2 * s.u) < 1 && Math.abs(s.height - lowest() - 2 * s.u) < 1, Math.round(withDock) + " then " + Math.round(lowest()) + " of " + s.height);
            s.destroy();
        }
        Qt.quit();
    }
}
