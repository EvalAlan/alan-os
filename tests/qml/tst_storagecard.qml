import QtQuick
import QtTest
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI
import "../../widgets/org.alanos.sysdisplay/contents/ui/DiskUse.js" as DiskUse

// Clicking a drive in each style opens what takes up its space; going into folders and back works.
// Run via tests/test_sysdisplay_qml.sh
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
        name: "StorageCard"
        when: windowShown
        function named(item, name) { return root.all(item, it => it.objectName === name && it.visible); }
        function names(card) { return named(card, "folder").map(r => r.modelData.name); }
        function test_card_data() { return ["GlassColumn", "InstrumentPanel", "FloatingType", "FloatingPanel"].map(n => ({ tag: n })); }
        function test_card(row) {
            data.useAsks = [];
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/" + row.tag + ".qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
            wait(100);
            const card = s.storageCard, drives = named(s, "drive");
            compare(drives.length, 3); verify(!card.visible);
            mouseClick(drives[0]); verify(card.visible, "a click on a drive opens it"); wait(50);
            compare(data.useAsks, ["open /"]);
            verify(card.x >= 0 && card.y >= 0 && card.x + card.width <= s.width && card.y + card.height <= s.height, "on screen");
            compare(card.bare, row.tag.startsWith("Floating"));
            compare(card.here, "/home/sam", "starts where the space is");
            compare(names(card).slice(0, 2), ["Games", "Videos"]); compare(names(card)[9], "everything else");
            for (const r of named(card, "folder")) verify(r.mapToItem(card, 0, r.height).y <= card.height - 1.2 * card.u, "rows inside the card");
            mouseClick(named(card, "folder")[0]); wait(50);
            compare(card.here, "/home/sam/Games"); compare(names(card), ["Space Game", "Racing", "everything else"]);
            mouseClick(named(card, "folder")[0]); wait(50);
            compare(card.here, "/home/sam/Games", "a folder with nothing big inside isn't entered");
            const up = named(card, "crumb"); compare(up.map(c => c.text), ["/", "home", "sam", "Games"]);
            mouseClick(up[0]); wait(50); compare(names(card), ["home", "usr", "var", "everything else"]);
            mouseClick(named(card, "measure")[0]); compare(data.useAsks[1], "measure /");
            mouseClick(named(card, "ssd2Tab")[0]); wait(50);
            compare(data.useAsks[2], "open /mnt/ssd2"); verify(named(card, "storageMessage").length === 1); compare(named(card, "folder").length, 0);
            data.measuring = { "/mnt/ssd2": true }; wait(20); verify(/first time/.test(named(card, "storageMessage")[0].text)); data.measuring = {};
            s.weatherOpen = true; verify(!card.visible, "one card at a time"); s.weatherOpen = false;
            s.openStorage("/mnt/data"); compare(card.tab, 2);
            mouseClick(s, 5, 5); verify(!card.visible, "a click outside closes it");
            s.destroy();
        }
        function test_index() {
            compare(DiskUse.index({}), null); compare(DiskUse.index({ mount: "/", folders: [] }), null);
            const use = DiskUse.index({ mount: "/mnt/d", at: 1000, took: 2, used: 100, folders: [["/mnt/d", 100], ["/mnt/d/a", 60], ["/mnt/d/__proto__", 30]] });
            compare(DiskUse.start(use), "/mnt/d");
            compare(DiskUse.rows(use, "/mnt/d", 9).map(r => r.name + " " + r.size), ["a 60", "__proto__ 30", "everything else 10"]);
            compare(DiskUse.trail(use, "/mnt/d/a").map(c => c.path), ["/mnt/d", "/mnt/d/a"]);
            compare(DiskUse.rows(use, "/gone", 9), []);
            compare([30, 600, 7200, 200000].map(s => DiskUse.age(1000, 1000 + s)), ["just now", "10 min ago", "2 h ago", "2 d ago"]);
            verify(!DiskUse.stale(use, 1100)); verify(DiskUse.stale(use, 5000)); verify(DiskUse.stale(null, 0));
            verify(!DiskUse.stale(Object.assign({}, use, { took: 300 }), 5000), "a slow drive is measured once a day");
        }
    }
}
