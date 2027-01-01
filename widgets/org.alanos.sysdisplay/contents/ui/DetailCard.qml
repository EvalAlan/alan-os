import QtQuick
import QtQuick.Layouts
import "Fmt.js" as Fmt
import "LongHistory.js" as LongHistory

// More about one tile, opened by clicking it in any style: its history over 10 minutes, an hour or
// a day, and for the processor and memory the apps using the most of it.
PopCard {
    id: card
    property string subject: "cpu"      // cpu, gpu, memory, network or temps
    readonly property bool hasApps: subject === "cpu" || subject === "memory"
    readonly property string view: tabs[tab] ? tabs[tab].id : ""
    readonly property var ranges: ({ minutes: 600, hour: 3600, day: 86400 })

    tabs: (hasApps ? [{ id: "apps", text: "Top apps" }] : []).concat([{ id: "minutes", text: "10 minutes" }, { id: "hour", text: "1 hour" }, { id: "day", text: "24 hours" }])
    note: ({ cpu: "CPU", gpu: "GPU", memory: "Memory", network: "Network", temps: "Temperatures" })[subject]

    function show(what) {
        const apps = what === "processes" || what === "memory";
        subject = what === "processes" ? "cpu" : what;
        tab = apps || !hasApps ? 0 : 1;
    }

    readonly property var graphs: {
        if (!sys) return [];
        const pct = v => Fmt.pct(v), deg = v => Fmt.temp(v), a = pal.accent, w = pal.warn;
        return ({
            cpu: [{ title: "Load", key: "cpu", color: a, max: 100, text: pct }, { title: "Temperature", key: "cpuTemp", color: w, max: 100, text: deg }]
                .concat(isFinite(sys.cpuPower) ? [{ title: "Power", key: "cpuPower", color: pal.gpu, max: 0, least: 50, text: v => Fmt.num(v) + " W" }] : []),
            gpu: [{ title: "Load", key: "gpu", color: pal.gpu, max: 100, text: pct }, { title: "Hotspot temperature", key: "gpuTemp", color: w, max: 110, text: deg },
                  { title: "Power", key: "gpuPower", color: a, max: sys.gpuPowerCap > 0 ? sys.gpuPowerCap : 0, text: v => Fmt.num(v) + " W" }],
            memory: [{ title: "In use", key: "memory", color: pal.ram, max: 100, text: pct }, { title: "Swap", key: "swap", color: w, max: 100, text: pct }],
            network: [{ title: "Download", key: "down", color: a, max: 0, least: 102400, text: v => Fmt.rate(v) }, { title: "Upload", key: "up", color: w, max: 0, least: 102400, text: v => Fmt.rate(v) }]
        })[subject] || [];
    }
    function clock(t) { return Qt.formatTime(new Date(t * 1000), Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss/, "")); }

    // the apps, by processor or by memory
    ColumnLayout {
        visible: card.view === "apps"
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 0
        Repeater {
            id: apps
            readonly property var rows: !card.open || card.view !== "apps" ? [] : (card.subject === "memory" ? card.sys.memoryApps : card.sys.processes).slice(0, 11)
            readonly property real largest: Math.max.apply(null, rows.map(measure).concat(1e-9))
            function measure(r) { return (card.subject === "memory" ? r.memory : r.cpu) || 0; }
            model: rows
            delegate: RowLayout {
                id: app
                required property var modelData
                objectName: "app"
                Layout.fillWidth: true; Layout.preferredHeight: 1.5 * card.u
                spacing: 0.8 * card.u
                Row {
                    Layout.preferredWidth: 14 * card.u; Layout.maximumWidth: 14 * card.u
                    spacing: 0.4 * card.u
                    Text {
                        id: appName
                        width: Math.min(implicitWidth, 14 * card.u - (times.visible ? times.width + 0.4 * card.u : 0))
                        text: app.modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight
                        color: card.ink; font.family: card.uiFont; font.pixelSize: 0.8 * card.u; font.weight: card.bare ? Font.Light : Font.Normal
                    }
                    Text { id: times; visible: app.modelData.count > 1; anchors.baseline: appName.baseline; text: "×" + app.modelData.count; color: card.inkSoft; font.family: card.uiFont; font.pixelSize: 0.68 * card.u }
                }
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredHeight: card.bare ? Math.max(2, 0.16 * card.u) : 0.35 * card.u
                    radius: height / 2; color: card.track
                    Rectangle {
                        height: parent.height; radius: height / 2; width: Math.max(height, parent.width * apps.measure(app.modelData) / apps.largest)
                        color: card.bare ? card.inkSoft : card.subject === "memory" ? card.pal.ram : card.pal.accent
                    }
                }
                Value { pal: card.pal; family: card.mono; size: 0.78 * card.u; color: card.subject === "memory" ? card.inkSoft : card.ink; horizontalAlignment: Text.AlignRight; text: Fmt.num(app.modelData.cpu, 1) + "%"; Layout.preferredWidth: 3.4 * card.u }
                Value { pal: card.pal; family: card.mono; size: 0.78 * card.u; color: card.subject === "memory" ? card.ink : card.inkSoft; horizontalAlignment: Text.AlignRight; text: Fmt.bytes(app.modelData.memory); Layout.preferredWidth: 4.2 * card.u }
            }
        }
        Item { Layout.fillHeight: true }
    }

    // temperatures: every sensor, with its reading now, its own line and its peak
    ColumnLayout {
        id: sensors
        visible: card.subject === "temps"
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 0.5 * card.u
        readonly property int count: card.open && visible && card.sys ? card.sys.temps.length : 0
        // by key, read again with each new point rather than with each new reading
        readonly property var past: {
            const tick = card.sys ? card.sys.longTick : 0, now = Date.now() / 1000, out = {};
            if (!count || tick < 0) return out;
            card.sys.temps.forEach(t => { const k = LongHistory.sensorKey(t); out[k] = LongHistory.read(card.sys.longHistory, k, card.ranges[card.view] || 600, 60, now); });
            return out;
        }
        readonly property real since: { const k = Object.keys(past)[0]; return k ? past[k].since : NaN; }
        GridLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            columns: Math.max(4, Math.ceil(sensors.count / 4)); uniformCellWidths: true; uniformCellHeights: true
            columnSpacing: 1.4 * card.u; rowSpacing: 0.5 * card.u
            Repeater {
                model: sensors.count
                delegate: ColumnLayout {
                    id: sensor
                    required property int index
                    readonly property var about: card.sys.temps[index] || { key: "", kind: "", name: "", value: NaN, warn: 80, hot: 90 }
                    readonly property var past: sensors.past[LongHistory.sensorKey(about)] || { values: [], peak: NaN }
                    readonly property color heat: Fmt.tempColor(about.value, card.pal.accent, card.pal.warn, card.pal.hot, about.warn, about.hot)
                    objectName: "sensor"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    spacing: 0.1 * card.u
                    Caption {
                        objectName: "sensorName"
                        Layout.fillWidth: true; elide: Text.ElideRight
                        pal: card.pal; color: card.inkSoft; size: 0.55 * card.u
                        text: (sensor.about.kind === "board" ? "Board " : "") + sensor.about.name
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text { id: reading; text: Fmt.num(sensor.about.value) + "°"; color: card.ink; font.family: card.uiFont; font.weight: Font.Light; font.pixelSize: 1.25 * card.u }
                        Item { Layout.fillWidth: true }
                        Value { pal: card.pal; family: card.mono; size: 0.6 * card.u; color: card.inkSoft; visible: isFinite(sensor.past.peak); text: "peak " + Fmt.num(sensor.past.peak) + "°" }
                    }
                    // 20 °C to a little over where this sensor counts as hot
                    HistoryGraph {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        values: sensor.past.values.map(v => Math.max(0, v - 20)); maxValue: Math.max(30, sensor.about.hot - 10)
                        color: sensor.heat; gridLines: 0; dot: false
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Caption { pal: card.pal; color: card.inkSoft; size: 0.55 * card.u; text: isFinite(sensors.since) ? "since " + card.clock(sensors.since) : "the history lines start in half a minute" }
            Item { Layout.fillWidth: true }
            Caption { pal: card.pal; color: card.inkSoft; size: 0.55 * card.u; text: "°C · now" }
        }
    }

    // the history, one graph per reading
    ColumnLayout {
        id: history
        visible: card.view !== "apps" && card.subject !== "temps"
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 0.7 * card.u
        readonly property var got: {
            const tick = card.sys ? card.sys.longTick : 0, now = Date.now() / 1000;      // tick: read again with each new point
            if (!card.open || card.view === "apps" || tick < 0) return [];
            return card.graphs.map(g => LongHistory.read(card.sys.longHistory, g.key, card.ranges[card.view], 160, now));
        }
        readonly property bool ready: got.length > 0 && got[0].values.length > 1
        Repeater {
            model: history.ready ? card.graphs.length : 0
            delegate: ColumnLayout {
                id: graph
                required property int index
                readonly property var about: card.graphs[index] || card.graphs[0]
                readonly property var got: history.got[index] || { values: [], peak: NaN, average: NaN }
                objectName: "graph"
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 0.3 * card.u
                RowLayout {
                    Layout.fillWidth: true
                    Caption { pal: card.pal; color: graph.about.color; size: 0.6 * card.u; text: graph.about.title }
                    Item { Layout.fillWidth: true }
                    Value { pal: card.pal; family: card.mono; size: 0.7 * card.u; color: card.inkSoft; text: "peak " + graph.about.text(graph.got.peak) + " · average " + graph.about.text(graph.got.average) }
                }
                HistoryGraph {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    values: graph.got.values; color: graph.about.color; gridLines: 1; gridColor: card.track
                    maxValue: graph.about.max > 0 ? graph.about.max : Math.max(graph.about.least || 0, Math.max.apply(null, graph.got.values.concat(0)) * 1.15)
                }
            }
        }
        RowLayout {
            visible: history.ready
            Layout.fillWidth: true
            Caption { objectName: "since"; pal: card.pal; color: card.inkSoft; size: 0.55 * card.u; text: history.ready ? "since " + card.clock(history.got[0].since) : "" }
            Item { Layout.fillWidth: true }
            Caption { pal: card.pal; color: card.inkSoft; size: 0.55 * card.u; text: "now" }
        }
        Text {
            objectName: "historyMessage"
            visible: !history.ready
            Layout.fillWidth: true; Layout.fillHeight: true
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
            color: card.inkSoft; font.family: card.uiFont; font.pixelSize: 0.9 * card.u
            text: "The history starts when the display does. The first points appear in half a minute."
        }
    }
}
