import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// While a game runs, every style shows its frame rate in the GPU block (the Instrument panel's
// header no longer carries it); with no game, no style mentions fps. Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    width: 1920; height: 1050
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    UI.SysPalette { id: pal }
    MockData { id: data; busy: true }

    // visible text under an item, in order, joined so "118" and "fps" in neighbouring labels read as one
    function texts(it) {
        let out = [];
        if (!it || !it.visible) return out;
        if (it.text !== undefined && typeof it.text === "string" && it.text !== "") out.push(it.text.replace(/<[^>]*>/g, ""));
        for (const c of it.children) out = out.concat(texts(c));
        return out;
    }
    function firstGlass(it) {
        if (it.captureRect !== undefined && it.visible) return it;
        for (const c of it.children) { const g = firstGlass(c); if (g) return g; }
        return null;
    }
    // the block a style titles "GPU" (a Section's title, a Floating line's label)
    function gpuBlock(it) {
        if (it.title === "GPU" && it.children.length > 1 || it.label === "GPU") return it;
        for (const c of it.children) { const g = gpuBlock(c); if (g) return g; }
        return null;
    }
    function check(file, label) {
        const isPanel = /Panel/.test(file);      // both panels share one layout
        const comp = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/" + file);
        if (comp.status !== Component.Ready) { ok(label + " loads", false, comp.errorString()); return; }
        const s = comp.createObject(root, { sys: data, pal: pal, width: root.width, height: root.height });

        data.gaming = true; data.gameFps = 118;
        s.forceLayout && s.forceLayout();
        let all = texts(s).join(" ");
        ok(label + " shows fps while gaming", /118\s*fps/.test(all), all.slice(0, 160));
        if (!isPanel) {
            const gpu = texts(gpuBlock(s)).join(" ");
            ok(label + " fps is in the GPU block", /118\s*fps/.test(gpu), gpu);
            ok(label + " fps is only in the GPU block", (all.match(/fps/g) || []).length === (gpu.match(/fps/g) || []).length, all.slice(0, 200));
        }
        if (isPanel) {
            const head = texts(firstGlass(s)).join(" ");
            ok(label + " header has no fps", !/fps/i.test(head), head);
        }
        data.gameFps = NaN;
        all = texts(s).join(" ");
        ok(label + " unknown fps shows a dash", /—\s*fps/.test(all) && !/NaN/.test(all), all.slice(0, 160));

        data.gaming = false;
        all = texts(s).join(" ");
        ok(label + " no fps without a game", !/fps/i.test(all));
        // a local AI model: its speed and name where a game's frame rate goes
        data.ai = true; data.aiState = "generating";
        all = texts(s).join(" ");
        const gpuAi = isPanel ? all : texts(gpuBlock(s)).join(" ") + " " + all;
        ok(label + " shows the model's speed", /97\s*tok\/s/.test(gpuAi), all.slice(0, 200));
        ok(label + " names the model", /gpt-oss-20b/.test(all), all.slice(0, 300));
        if (!isPanel) {
            const gpu = texts(gpuBlock(s)).join(" ");
            ok(label + " speed is in the GPU block", /97\s*tok\/s/.test(gpu), gpu);
        }
        data.aiState = "idle";
        all = texts(s).join(" ");
        ok(label + " idle model shows its last run", /95\s*tok\/s/.test(all) && !/NaN|undefined/.test(all), all.slice(0, 200));
        data.gaming = true;
        all = texts(s).join(" ");
        ok(label + " a game comes first", /fps/.test(all) && !/tok\/s/.test(all), all.slice(0, 200));
        data.gaming = false; data.ai = false;
        all = texts(s).join(" ");
        ok(label + " nothing without a model", !/tok\/s|gpt-oss/.test(all));
        // weather, from the tray widget's station; hidden when there is none
        const wx = data.weather;
        ok(label + " shows the weather in °F", /32\s*°F/.test(all), all.slice(0, 200));
        ok(label + " names the town", /North Tonawanda/i.test(all), all.slice(0, 260));
        ok(label + " shows the wind, not a high/low that reads like lat/long", /8 mph SSW/i.test(all) && !/\bH 43/.test(all), all.slice(0, 260));
        if (isPanel) {
            const head = texts(firstGlass(s)).join(" ");
            ok(label + " header has the forecast days", /Sun.*Mon.*Tue/.test(head), head);
            ok(label + " header makes room: no procs", !/procs/.test(head), head);
        }
        data.weather = null;
        all = texts(s).join(" ");
        ok(label + " no weather without a station", !/°F/.test(all) && !/undefined|NaN/.test(all), all.slice(0, 200));
        data.weather = wx;
        s.destroy();
    }
    Component.onCompleted: {
        check("InstrumentPanel.qml", "panel");
        check("GlassColumn.qml", "column");
        check("FloatingType.qml", "floating");
        check("FloatingPanel.qml", "floating panel");
        Qt.quit();
    }
}
