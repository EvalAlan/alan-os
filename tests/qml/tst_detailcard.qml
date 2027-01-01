import QtQuick
import QtTest
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI
import "../../widgets/org.alanos.sysdisplay/contents/ui/LongHistory.js" as LongHistory

// Clicking a tile, section or line opens its history and top apps. Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    UI.SysPalette { id: pal }
    MockData { id: data }
    function all(it, test, out) {
        out = out || [];
        if (test(it)) out.push(it);
        for (const c of it.children) all(c, test, out);
        return out;
    }
    TestCase {
        name: "DetailCard"
        when: windowShown
        function named(item, name) { return root.all(item, it => it.objectName === name && it.visible); }
        // the caption to click in each style, what it opens, and the view it opens on
        function test_click_data() {
            const out = [], add = (style, rows) => rows.forEach(r => out.push({ tag: style + " " + r[0], style: style, caption: r[0], subject: r[1], view: r[2], graphs: r[3] }));
            const shared = [["CPU", "cpu", "minutes", 3], ["GPU", "gpu", "minutes", 3], ["Memory", "memory", "apps", 2], ["Network", "network", "minutes", 2], ["Top processes", "cpu", "apps", 3]];
            const temps = [["Temperatures · °C", "temps", "minutes", 3]];
            add("InstrumentPanel", shared.concat(temps)); add("FloatingPanel", shared.concat(temps)); add("GlassColumn", shared.concat([["RAM", "memory", "apps", 2]]));
            add("FloatingType", [["CPU", "cpu", "minutes", 3], ["GPU", "gpu", "minutes", 3], ["RAM", "memory", "apps", 2], ["NET", "network", "minutes", 2]]);
            return out;
        }
        function test_click(row) {
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/" + row.style + ".qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
            wait(60);
            const card = s.detailCard;
            // every place that shows the word opens it: the column has a ring and a section for each.
            // In the panels a cell of the Temperatures tile may carry the same word, and opens that tile's.
            const caps = root.all(s, it => it.text === row.caption && it.visible);
            const heading = root.all(s, it => it.text === "Temperatures · °C" && it.visible)[0];
            const tempsTop = heading ? heading.mapToItem(s, 0, 0).y : Infinity;
            verify(caps.length > 0, "caption found");
            for (const cap of caps.reverse()) {     // the heading last, so its card is the one checked below
                s.closeCards(); mouseClick(cap); wait(60);
                verify(card.visible, "a click opens it");
                compare(card.subject, cap.mapToItem(s, 0, 0).y >= tempsTop ? "temps" : row.subject);
            }
            compare(card.view, row.view);
            verify(card.x >= 0 && card.y >= 0 && card.x + card.width <= s.width && card.y + card.height <= s.height, "on screen");
            if (row.view === "apps") {
                const apps = named(card, "app"); verify(apps.length >= 8, apps.length);
                for (const a of apps) verify(a.mapToItem(card, 0, a.height).y <= card.height - card.u, "apps inside the card");
                const key = row.subject === "memory" ? "memory" : "cpu";
                for (let i = 1; i < apps.length; i++) verify(apps[i - 1].modelData[key] >= apps[i].modelData[key], "sorted by " + key);
            }
            mouseClick(named(card, "hourTab")[0]); wait(60);
            if (row.subject === "temps") {
                const cells = named(card, "sensor"), names = named(card, "sensorName").map(n => n.text);
                compare(cells.length, data.temps.length, "every sensor is there");
                compare(new Set(names).size, names.length, "each with its own name: " + names);
                for (const c of cells) {
                    verify(c.past.values.length > 30 && c.past.peak >= c.about.value - 5, c.about.key);
                    verify(c.mapToItem(card, 0, c.height).y <= card.height - card.u && c.height > 2.5 * card.u, "fits");
                }
                s.destroy(); return;
            }
            const graphs = named(card, "graph"); compare(graphs.length, row.graphs);
            for (const g of graphs) { verify(g.got.values.length > 100 && g.got.peak >= g.got.average, g.about.title); verify(g.height > 2 * card.u, "room to read it"); }
            verify(/^since /.test(named(card, "since")[0].text));
            s.weatherOpen = true; verify(!card.visible, "one card at a time"); s.closeCards(); verify(!s.cardOpen);
            s.destroy();
        }
        function test_no_history_yet() {
            const full = data.longHistory; data.longHistory = LongHistory.create();
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/InstrumentPanel.qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
            s.openDetail("gpu", s); wait(30);
            compare(named(s.detailCard, "historyMessage").length, 1); compare(named(s.detailCard, "graph").length, 0);
            s.destroy(); data.longHistory = full;
        }
        function test_no_cpu_power() {
            const watts = data.cpuPower; data.cpuPower = NaN;
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/InstrumentPanel.qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
            s.openDetail("cpu", s); wait(30);
            compare(named(s.detailCard, "graph").length, 2, "no power graph without readings");
            s.destroy(); data.cpuPower = watts;
        }
        function test_alike_sensors() {
            const got = LongHistory.sensors([{ key: "nvme/Composite", kind: "ssd", name: "NVMe 1", value: 40 }, { key: "nvme/Composite", kind: "ssd", name: "NVMe 2", value: 50 }, { key: "x", kind: "hdd", name: "HDD", value: NaN }]);
            compare(Object.keys(got).map(k => got[k]), [40, 50], "two alike drives keep their own history");
        }
        function test_history() {
            const h = LongHistory.create();
            for (let t = 0; t <= 100; t++) LongHistory.feed(h, { a: t < 50 ? 10 : 30, b: NaN }, 1000 + t);
            compare(h.points.length, 10);
            const r = LongHistory.read(h, "a", 600, 5, 1100);
            compare(r.values, [10, 10, 20, 30, 30]); compare(r.peak, 30); compare(r.average, 20); compare(r.since, 1000);
            verify(isNaN(LongHistory.read(h, "b", 600, 5, 1100).peak), "unknown stays unknown");
            compare(LongHistory.read(h, "a", 30, 5, 1100).since, 1070);
            LongHistory.feed(h, { a: 1 }, 1100 + 90000); compare(h.points.length, 0, "a day is kept, not more");
        }
    }
}
