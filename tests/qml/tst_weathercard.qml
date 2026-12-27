import QtQuick
import QtTest
import "../../widgets/org.alanos.sysdisplay/contents/ui" as UI

// Clicking the weather in each style opens the forecast card; its tabs, × and an outside click work.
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
        name: "WeatherCard"
        when: windowShown
        function named(item, name) { return root.all(item, it => it.objectName === name && it.visible); }
        function test_card_data() { return ["GlassColumn", "InstrumentPanel", "FloatingType", "FloatingPanel"].map(n => ({ tag: n })); }
        function test_card(row) {
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/" + row.tag + ".qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050 });
            wait(100);
            const card = s.weatherCard, weather = named(s, "weather")[0], asks = data.forecastAsks;
            verify(weather); verify(!card.visible);
            compare(card.bare, row.tag.startsWith("Floating"), "the floating styles go without glass");
            mouseClick(weather); verify(card.visible, "a click opens it");
            compare(data.forecastAsks, asks + 1);
            wait(50);
            verify(card.x >= 0 && card.y >= 0 && card.x + card.width <= s.width && card.y + card.height <= s.height, "on screen");
            const w = weather.mapToItem(s, 0, 0, weather.width, weather.height);
            verify(w.x >= card.x + card.width || w.y + w.height <= card.y, "clear of the weather itself");
            compare(named(card, "hour").length, 24);
            if (row.tag === "FloatingPanel") {
                wait(400);
                const tiles = root.all(s, it => it.captureRect !== undefined && it !== card && it !== s.storageCard && it !== s.detailCard);
                compare(tiles.filter(t => t.opacity === 1).length, 1, "only the header stays bright behind the forecast");
            }
            for (const h of named(card, "hour")) verify(h.mapToItem(card, 0, h.height).y <= card.height - card.u, "hours inside the card");
            const last = named(card, "hour")[11];
            verify(last.mapToItem(card, last.width, 0).x > card.width - 2 * card.u, "hours use the card's whole width");
            mouseClick(named(card, "dailyTab")[0]); wait(50);
            compare(named(card, "day").length, 10); compare(named(card, "hour").length, 0);
            for (const d of named(card, "day")) verify(d.mapToItem(card, d.width, d.height).y <= card.height - card.u && d.mapToItem(card, d.width, 0).x <= card.width, "days inside the card");
            mouseClick(card, 5, card.height - 5); verify(card.visible, "a click on the card keeps it");
            mouseClick(named(card, "closeCard")[0]); verify(!card.visible, "× closes it");
            mouseClick(weather); verify(card.visible);
            mouseClick(s, 5, s.height - 5); verify(!card.visible, "a click outside closes it");
            mouseClick(weather); verify(card.visible); mouseClick(weather); verify(!card.visible, "a second click closes it");
            s.destroy();
        }
        function test_fallback() {
            const forecast = data.forecast, w = data.weather;
            data.forecast = null; data.forecastState = "none";
            data.weather = Object.assign({}, w, { outlook: [{ day: "Tonight", icon: "weather-clouds", summary: "cloudy", high: NaN, low: 30, rain: NaN }, { day: "Mon", icon: "weather-clouds", summary: "cloudy", high: 40, low: 31, rain: NaN }] });
            const s = Qt.createComponent("../../widgets/org.alanos.sysdisplay/contents/ui/GlassColumn.qml").createObject(root, { sys: data, pal: pal, width: 1920, height: 1050, weatherOpen: true });
            wait(50);
            verify(/no hourly/.test(named(s.weatherCard, "cardMessage")[0].text));
            s.weatherCard.tab = 1; wait(50);
            compare(named(s.weatherCard, "day").length, 2); compare(named(s.weatherCard, "cardMessage").length, 0);
            data.weather = w; data.forecast = forecast; data.forecastState = "ready";
            s.destroy();
        }
    }
}
