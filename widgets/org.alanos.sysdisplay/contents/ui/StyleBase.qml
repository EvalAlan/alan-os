import QtQuick
import org.kde.kirigami as Kirigami
import "Ai.js" as Ai

// What every style gets from main.qml, plus the shared size unit: u = 1% of the width,
// the same unit as the mockups (1cqw).
Item {
    property var sys
    property var pal
    property Item wallpaper: null
    readonly property real u: width / 100
    readonly property string uiFont: Kirigami.Theme.defaultFont.family
    readonly property string mono: Kirigami.Theme.fixedWidthFont.family

    // the weather (°F, mph), or a blank stand-in while there is none, so bindings never read null
    readonly property bool hasWeather: !!(sys && sys.weather)
    readonly property var wx: hasWeather ? sys.weather : ({ place: "", temp: NaN, condition: "", icon: "", high: NaN, low: NaN, wind: "", days: [] })

    // a game's frame rate or, with no game, the local AI model's speed: shown with the GPU (Ai.js)
    readonly property var spot: Ai.spotlight(sys)

    // the time in the user's short format, without seconds ("3:34 PM" or "15:34")
    property string time: ""
    function updateTime() { time = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss/, "")); }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: parent.updateTime() }
}
