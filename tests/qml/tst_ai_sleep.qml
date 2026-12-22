import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// An idle model must be left to fall asleep: llama-server counts every /slots request as use, so
// the display may ask for /slots only while the model works. Run via tests/test_sysdisplay_qml.sh
Item {
    id: root
    function ok(name, cond, detail) { console.warn((cond ? "PASS " : "FAIL ") + name + (detail === undefined ? "" : ": " + detail)); }
    property bool metrics: true
    property bool working: false
    property int decoded: 0
    property var asked: []
    function count(what) { return asked.filter(u => u.endsWith(what)).length; }
    UI.SystemData {
        id: d
        function fetch(url, done) {     // a pretend llama-server
            root.asked.push(url);
            if (url.endsWith("/models")) done(JSON.stringify({ data: [{ id: "m" }] }));
            else if (url.endsWith("/props")) done(JSON.stringify({ model_ftype: "Q4", is_sleeping: false, endpoint_metrics: root.metrics, default_generation_settings: { n_ctx: 65536 } }));
            else if (url.endsWith("/metrics")) done("llamacpp:requests_processing " + (root.working ? 1 : 0) + "\n");
            else done(JSON.stringify([{ id: 0, id_task: 7, n_ctx: 65536, is_processing: root.working, n_prompt_tokens: 500, next_token: [{ n_decoded: root.decoded += 50 }] }]));
        }
    }
    property int step: 0
    Timer {
        interval: 3400; running: true; repeat: true
        onTriggered: {
            if (root.step === 0) {
                ok("idle: the display is asking", root.count("/metrics") >= 2, root.count("/metrics"));
                ok("idle: never asks for /slots", root.count("/slots") === 0, root.count("/slots"));
                ok("idle: model, state and context size shown", d.aiModel === "m" && d.aiState === "idle" && d.aiContextSize === 65536, [d.aiModel, d.aiState, d.aiContextSize]);
                root.working = true;
            } else if (root.step === 1) {
                ok("working: reads the speed from /slots", root.count("/slots") >= 2 && d.aiState === "generating" && d.aiRate > 0, [root.count("/slots"), d.aiState, d.aiRate]);
                root.working = false;
            } else if (root.step === 2) {
                ok("finished: idle, the run's speed kept", d.aiState === "idle" && d.aiLastRate > 0 && d.aiContext === 500, [d.aiState, d.aiLastRate, d.aiContext]);
                root.asked = [];
            } else if (root.step === 3) {
                ok("finished: leaves /slots alone again", root.count("/slots") === 0 && root.count("/metrics") >= 2, root.asked.length);
                root.metrics = false;
            } else if (root.step === 5) {
                ok("a server without --metrics still works", root.count("/slots") >= 2, root.count("/slots"));
                Qt.quit();
            }
            root.step++;
        }
    }
}
