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
        eq("every day kept for the card", w.outlook.length, 5);
        eq("feed for a BBC station", Weather.forecastUrl("bbcukmet|weather|North Tonawanda, United States, US|5129245"), "https://weather-broker-cdn.api.bbci.co.uk/en/forecast/aggregated/5129245");
        eq("no feed for other providers", Weather.forecastUrl("noaa|weather|Buffalo, NY"), "");
        eq("no feed without a place", [Weather.forecastUrl(""), Weather.forecastUrl("bbcukmet|weather|Somewhere"), Weather.forecastUrl("bbcukmet|weather|x|../y")], ["", "", ""]);
        // shaped like the feed at 1:30 AM in North Tonawanda (UTC-5), 2026-12-27
        const rep = (d, h, t, type, rain) => ({ localDate: d, timeslot: h, temperatureF: t, weatherType: type, weatherTypeText: "x", precipitationProbabilityInPercent: rain });
        const day = (d, hi, lo, type, rain, reports) => ({ summary: { report: { localDate: d, maxTempF: hi, minTempF: lo, weatherType: type, weatherTypeText: "Light Cloud", precipitationProbabilityInPercent: rain } }, detailed: { reports: reports } });
        const feed = { isNight: true, lastUpdated: "2026-12-27T01:26:53.804-05:00", forecasts: [
            day("2026-12-26", 38, 36, 2, null, [rep("2026-12-27", "00:00", 39, 2, 0), rep("2026-12-27", "01:00", 38, 2, 0), rep("2026-12-27", "05:00", 37, 0, 0)]),
            day("2026-12-27", 40, 35, 7, 2, Array.from({ length: 24 }, (_, i) => rep(i < 18 ? "2026-12-27" : "2026-12-28", (i < 4 ? "0" : "") + ((i + 6) % 24 < 10 && i >= 4 ? "0" : "") + (i + 6) % 24 + ":00", 36, 24, 50))),
            day("2026-12-28", 38, 32, 99, 7, [])] };
        const fc = Weather.parseForecast(feed, Date.parse("2026-12-27T01:30:00-05:00"));
        eq("hours start at the station's current hour", [fc.hours[0].hour, fc.hours[1].hour, fc.hours[2].hour], [1, 5, 6]);
        eq("a day of hours", fc.hours.length, 24);
        eq("hour details", [fc.hours[2].temp, fc.hours[2].icon, fc.hours[2].rain], [36, "weather-snow-scattered", 50]);
        eq("day names", fc.days.map(d => d.day), ["Tonight", "Today", "Mon"]);
        eq("tonight has no high", isNaN(fc.days[0].high) && fc.days[0].low === 36 && isNaN(fc.days[0].rain), true);
        eq("unknown weather type", fc.days[2].icon, "weather-none-available");
        const cloudy = { lastUpdated: "2026-12-27T06:26:00-05:00", forecasts: [{ summary: { report: { localDate: "2026-12-27", weatherType: 7, sunrise: "07:47", sunset: "16:47" } },
            detailed: { reports: ["07:00", "08:00", "16:00", "17:00"].map(t => rep("2026-12-27", t, 36, 7, 0)) } }] };
        eq("no sun in the icon after dark", Weather.parseForecast(cloudy, Date.parse("2026-12-27T06:30:00-05:00")).hours.map(h => h.icon), ["weather-clouds-night", "weather-clouds", "weather-clouds", "weather-clouds-night"]);
        eq("not a forecast", [Weather.parseForecast(null, 0), Weather.parseForecast({ error: 1 }, 0), Weather.parseForecast({ forecasts: [] }, 0)], [null, null, null]);
        eq("no station", Weather.sourceFrom("[General]\nfoo=bar\n"), "");
        Qt.quit();
    }
}
