import QtQuick
import org.kde.kirigami as Kirigami
import "Ai.js" as Ai

// What every style gets from main.qml, plus the shared size unit: u = 1% of the width,
// the same unit as the mockups (1cqw).
Item {
    id: base
    property var sys
    property var pal
    property Item wallpaper: null
    readonly property real u: width / 100
    property bool dockSpace: true       // a dock sits at the bottom of this screen (Configure)
    readonly property real bottomSpace: (dockSpace ? 6.2 : 2) * u
    readonly property string uiFont: Kirigami.Theme.defaultFont.family
    readonly property string mono: Kirigami.Theme.fixedWidthFont.family

    // the weather (°F, mph), or a blank stand-in while there is none, so bindings never read null
    readonly property bool hasWeather: !!(sys && sys.weather)
    readonly property var wx: hasWeather ? sys.weather : ({ place: "", temp: NaN, condition: "", icon: "", high: NaN, low: NaN, wind: "", days: [] })

    // the forecast card; each style says where it opens
    property bool weatherOpen: false
    onHasWeatherChanged: if (!hasWeather) weatherOpen = false
    property real cardX: 0
    property real cardY: 0
    readonly property alias weatherCard: weatherCard
    MouseArea { anchors.fill: parent; z: 9; visible: base.weatherOpen; onClicked: base.weatherOpen = false }
    // without the wallpaper's blur the glass is see-through: keep the readout behind it from showing
    Rectangle {
        z: 9; visible: weatherCard.visible && !base.wallpaper && !weatherCard.bare
        anchors.fill: weatherCard; radius: weatherCard.radius
        color: base.pal ? Qt.alpha(base.pal.glassBottom, 1) : "black"
    }
    WeatherCard {
        id: weatherCard
        z: 10
        x: Math.max(0, Math.min(base.width - width, base.cardX)); y: base.cardY
        sys: base.sys; pal: base.pal; wallpaper: base.wallpaper
        u: base.u; uiFont: base.uiFont; mono: base.mono
        open: base.weatherOpen
        onClosed: base.weatherOpen = false
    }

    // a game's frame rate or, with no game, the local AI model's speed: shown with the GPU (Ai.js)
    readonly property var spot: Ai.spotlight(sys)

    // the time in the user's short format, without seconds ("3:34 PM" or "15:34")
    property string time: ""
    function updateTime() { time = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss/, "")); }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: parent.updateTime() }
}
