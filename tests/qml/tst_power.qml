import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI
import "../../widgets/org.alanos.sysdisplay/contents/ui/Power.js" as Power

// CPU watts from the energy counter, and where each style shows them and the CPU+GPU total.
// Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data }
    UI.SystemData { id: live }
    function texts(it) {
        let out = [];
        if (!it.visible) return out;
        if (typeof it.text === "string" && it.text !== "") out.push(it);
        for (const c of it.children) out = out.concat(texts(c));
        return out;
    }
    Component.onCompleted: {
        const r = (uj, at) => ({ uj: uj, max: 65532610987, at: at });
        ok("watts from two readings", Power.watts(r(1e6, 10), r(125e6, 12)) === 62);
        ok("counter starting over", Math.abs(Power.watts(r(65532610987 - 24e6, 10), r(100e6, 12)) - 62) < 0.001);
        ok("first reading is unknown", isNaN(Power.watts(null, r(1e6, 10))));
        ok("after sleep is unknown", isNaN(Power.watts(r(1e6, 10), r(125e6, 4000))));
        ok("reset counter draws no spike", isNaN(Power.watts(r(5e9, 10), r(1e6, 12))));
        ok("same moment is unknown", isNaN(Power.watts(r(1e6, 10), r(1e6, 10))));
        live.parseFast("energy 1000000 65532610987 10"); live.parseFast("energy 125000000 65532610987 12");
        ok("read from sensors.sh", live.cpuPower === 62, live.cpuPower);
        live.parseFast("energy 126000000 65532610987 4000");
        ok("a gap keeps the last value", live.cpuPower === 62, live.cpuPower);
        live.parseFast("load 1 2 3 4");
        ok("unknown once it can't be read", isNaN(live.cpuPower), live.cpuPower);

        for (const busy of [false, true]) for (const style of ["InstrumentPanel", "FloatingPanel", "GlassColumn", "FloatingType"]) {
            data.busy = busy; data.cpuPower = busy ? 142 : 31;
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/" + style + ".qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
            const name = style + (busy ? " busy" : " idle"), cpu = busy ? "142 W" : "31 W", total = busy ? "433 W" : "79 W";
            const plain = it => it.text.replace(/<[^>]*>/g, "");
            const find = re => texts(s).filter(it => re.test(plain(it)));
            ok(name + " CPU watts by its clock", find(new RegExp("GHz · " + cpu)).length === 1);
            const t = find(new RegExp("CPU\\+GPU " + total));
            ok(name + " total, labelled", t.length === 1 && !t[0].truncated, t.map(plain).join("|") + (t[0] && t[0].truncated ? " CUT OFF" : ""));
            data.cpuPower = NaN;
            const all = texts(s).map(plain).join(" ");
            ok(name + " nothing without a reading", !/CPU\+GPU|— W|NaN/.test(all) && !/GHz · \d+ W ·? ?\d* ?THREADS/i.test(all));
            s.destroy();
        }
        Qt.quit();
    }
}
