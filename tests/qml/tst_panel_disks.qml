import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// The Instrument panel's storage tile: each drive's read and write, never pushing a row out of the tile.
// Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data; busy: true }
    function all(it, test, out) {
        out = out || [];
        if (test(it)) out.push(it);
        for (const c of it.children) all(c, test, out);
        return out;
    }
    function plain(t) { return t.replace(/<[^>]*>/g, ""); }
    property var panel
    property var counts: [3, 4, 5]
    property int step: 0
    readonly property var base: data.disks.slice()
    function load() {
        const n = counts[step], three = base;
        data.disks = Array.from({ length: n }, (_, i) => Object.assign({}, three[i % 3], { name: "disk" + i }));
        panel = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/InstrumentPanel.qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
        settle.start();
    }
    Component.onCompleted: load()
    Timer {
        id: settle
        interval: 400
        onTriggered: {
            const n = root.counts[root.step];
            const tile = root.all(panel, it => it.showIo !== undefined)[0];
            const io = root.all(tile, it => it.objectName === "diskIo" && it.visible);
            const rows = root.all(tile, it => it.modelData !== undefined && it.modelData.percent !== undefined);
            const bottom = Math.max.apply(null, rows.map(r => r.mapToItem(tile, 0, r.height).y));
            root.ok(n + " disks stay inside the tile", rows.length === n && bottom <= tile.height, Math.round(bottom) + " of " + Math.round(tile.height) + ", rates " + tile.showIo);
            root.ok(n + " disks: rates on every row or none", io.length === (tile.showIo ? n : 0), io.length);
            if (n === 3) root.ok("own rates per drive", io.length === 3 && plain(io[0].text) === "r 81.1 MB/s · w 141 KB/s" && plain(io[1].text) === "r 0 KB/s · w 0 KB/s", io.map(t => plain(t.text)).join(" | "));
            panel.destroy();
            if (++root.step < root.counts.length) root.load(); else Qt.quit();
        }
    }
}
