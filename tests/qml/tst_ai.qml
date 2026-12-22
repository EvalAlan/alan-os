import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Ai.js" as Ai

// Run via tests/test_sysdisplay_qml.sh (prints PASS or FAIL lines)
QtObject {
    function eq(name, got, want) {
        got = JSON.stringify(got); want = JSON.stringify(want);
        console.warn((got === want ? "PASS " : "FAIL ") + name + ": got " + got + " want " + want);
    }
    function slot(id, task, processing, decoded, prompt) {
        return { id: id, id_task: task, n_ctx: 65536, is_processing: processing, n_prompt_tokens: prompt,
                 next_token: [{ has_next_token: processing, n_decoded: decoded }] };
    }
    Component.onCompleted: {
        // /models from a router: every model with a status; the child's port is in its args
        const router = { data: [
            { id: "devstral", status: { value: "unloaded", args: ["llama-server", "--port", "1"] } },
            { id: "gpt-oss-20b", status: { value: "loaded", args: ["llama-server", "--port", "47895", "--alias", "gpt-oss-20b"] } }] };
        eq("router: the loaded model", Ai.model(router), { name: "gpt-oss-20b", port: 47895, state: "loaded" });
        eq("router: a loading model", Ai.model({ data: [{ id: "q", status: { value: "loading", args: [] } }] }), { name: "q", port: null, state: "loading" });
        eq("router: nothing loaded", Ai.model({ data: [router.data[0]] }), null);
        eq("lone server: its model", Ai.model({ data: [{ id: "gemma.gguf" }] }), { name: "gemma.gguf", port: null, state: "loaded" });
        eq("no answer", Ai.model(null), null);

        eq("props", Ai.props({ model_ftype: "MXFP4 MoE", is_sleeping: false, endpoint_metrics: true, default_generation_settings: { n_ctx: 65536 } }),
           { quant: "MXFP4 MoE", sleeping: false, metrics: true, contextSize: 65536 });
        eq("props asleep", Ai.props({ is_sleeping: true }), { quant: "", sleeping: true, metrics: false, contextSize: NaN });

        const metrics = n => "# HELP llamacpp:requests_processing Number of requests processing.\n# TYPE llamacpp:requests_processing gauge\nllamacpp:requests_processing " + n + "\nllamacpp:requests_deferred 3\n";
        eq("metrics: idle", Ai.busy(metrics(0)), false);
        eq("metrics: at work", Ai.busy(metrics(2)), true);
        eq("metrics: no answer", Ai.busy(null), false);

        eq("slots idle", Ai.slots([slot(0, 0, false, 600, 673), slot(1, -1, false, 0, 0)]).state, "idle");
        eq("slots reading the prompt", Ai.slots([slot(0, 3, true, 0, 2600)]).state, "reading");
        const gen = Ai.slots([slot(0, 3, true, 374, 448), slot(1, 4, true, 0, 9000)]);
        eq("slots generating", [gen.state, gen.decoded, gen.context, gen.contextSize], ["generating", { "0:3": 374 }, 9000, 65536]);

        // speed: deltas between readings; the first reading of a run gives none
        let t = Ai.step(null, Ai.slots([slot(0, 3, true, 100, 200)]), 10);
        eq("first reading has no rate", isNaN(t.rate), true);
        t = Ai.step(t, Ai.slots([slot(0, 3, true, 200, 300)]), 11);
        eq("tokens per second", t.rate, 100);
        t = Ai.step(t, Ai.slots([slot(0, 3, true, 250, 350)]), 12);
        eq("run average", [t.rate, t.last], [50, 75]);
        t = Ai.step(t, Ai.slots([slot(0, 3, false, 250, 350)]), 13);
        eq("idle: 0 now, the run's average kept", [t.rate, t.last], [0, 75]);
        t = Ai.step(t, Ai.slots([slot(0, 4, true, 30, 400)]), 14);
        eq("a new task starts without a burst", [isNaN(t.rate), t.last], [true, 75]);
        t = Ai.step(t, Ai.slots([slot(0, 4, true, 0, 400)]), 15);
        eq("reading a prompt is no rate", isNaN(t.rate), true);

        eq("short name", Ai.shortName("/models/x/Qwen3-30B.gguf"), "Qwen3-30B");
        eq("long name shortened", Ai.shortName("x".repeat(60)).length, 40);
        eq("context", Ai.context(673, 65536), "673 / 64k");
        eq("context unknown", Ai.context(NaN, NaN), "");
    }
}
