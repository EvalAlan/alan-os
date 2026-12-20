import QtQuick
import "../../widgets/org.alanos.sysdisplay/contents/ui/Weather.js" as Weather

// Parsing Plasma's weather engine data into what the display shows. Sample captured on Venus
// (BBC, North Tonawanda) on 2026-12-20. Run via tests/test_sysdisplay_qml.sh
Item {
    function eq(name, got, want) { console.warn((JSON.stringify(got) === JSON.stringify(want) ? "PASS " : "FAIL ") + name + ": got " + JSON.stringify(got) + " want " + JSON.stringify(want)); }
    readonly property var sample: ({
        "Condition Icon": "weather-none-available",
        "Place": "North Tonawanda, United States, US",
        "Temperature": 0, "Temperature Unit": 6001,
        "Wind Direction": "SSW", "Wind Speed": 13, "Wind Speed Unit": 9002,
        "Total Weather Days": 7,
        "Short Forecast Day 0": "Tonight|weather-overcast|thick cloud||0|27",
        "Short Forecast Day 1": "Sun|weather-showers-scattered|light rain|6|2|12",
        "Short Forecast Day 2": "Mon|weather-clouds|sunny intervals|4|0|0",
        "Short Forecast Day 3": "Tue|weather-clear|sunny|8|7|1",
        "Short Forecast Day 4": "Wed|weather-showers-scattered|light rain|13|13|40"
    })
    Component.onCompleted: {
        const w = Weather.parse(sample);
        eq("temperature in °F", w.temp, 32);
        eq("condition falls back to tonight", w.condition, "thick cloud");
        eq("icon falls back to tonight", w.icon, "weather-overcast");
        eq("high from the first day that has one", w.high, 43);
        eq("low from tonight", w.low, 32);
        eq("wind already in mph", w.wind, "13 mph SSW");
        eq("next three days", w.days.map(d => d.day), ["Sun", "Mon", "Tue"]);
        eq("day highs in °F", w.days.map(d => d.high), [43, 39, 46]);
        eq("day icons", w.days[2].icon, "weather-clear");
        const f = Weather.parse(Object.assign({}, sample, { "Temperature": -4, "Temperature Unit": 6002, "Wind Speed": 20, "Wind Speed Unit": 9001 }));
        eq("fahrenheit kept", f.temp, -4);
        eq("km/h to mph", f.wind, "12 mph SSW");
        eq("current conditions win when present", Weather.parse(Object.assign({}, sample, { "Current Conditions": "Light Snow", "Condition Icon": "weather-snow" })).condition, "light snow");
        eq("town name only", w.place, "North Tonawanda");
        const noPlace = Object.assign({}, sample); delete noPlace["Place"];
        eq("no place", Weather.parse(noPlace).place, "");
        eq("placeholder tonight high falls back to tomorrow", Weather.parse(Object.assign({}, sample, { "Short Forecast Day 0": "Tonight|weather-overcast|thick cloud|N/U|0|27" })).high, 43);
        eq("no data", Weather.parse({}), null);
        eq("unknown temperature", isNaN(Weather.parse(Object.assign({}, sample, { "Temperature": "N/A" })).temp), true);
        const rc = "[Containments][106][Applets][166][Configuration][WeatherStation]\nplaceDisplayName=North Tonawanda, United States, US\nplaceInfo=North Tonawanda, United States, US|5129245\nprovider=bbcukmet\n\n[Other]\nx=1\n";
        eq("station from the tray widget", Weather.sourceFrom(rc), "bbcukmet|weather|North Tonawanda, United States, US|5129245");
        eq("no station", Weather.sourceFrom("[General]\nfoo=bar\n"), "");
        Qt.quit();
    }
}
