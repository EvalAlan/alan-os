import QtQuick
import org.kde.kirigami as Kirigami
import "Ai.js" as Ai
import "Fmt.js" as Fmt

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
    // what takes up space on the drives, opened by clicking one of them; also placed by each style
    property bool storageOpen: false
    property real storageX: 0
    property real storageY: 0
    readonly property alias storageCard: storageCard
    function openStorage(mount) { storageCard.show(mount); storageOpen = true; }

    // more about a tile: its history and top apps. It opens over the clicked item, or beside the
    // readout where a style says so (cardsBeside).
    property bool detailOpen: false
    property bool cardsBeside: false
    property real detailX: 0
    property real detailY: 0
    readonly property alias detailCard: detailCard
    function openDetail(subject, item) {
        const p = item.mapToItem(base, 0, 0);
        detailX = cardsBeside ? cardX : p.x;
        detailY = p.y;
        detailCard.show(subject);
        detailOpen = true;
    }

    // one card at a time, over everything else; a click outside closes it
    property bool bare: false           // no glass (the floating styles)
    readonly property bool cardOpen: weatherOpen || storageOpen || detailOpen
    function closeCards() { weatherOpen = false; storageOpen = false; detailOpen = false; }
    onWeatherOpenChanged: if (weatherOpen) { storageOpen = false; detailOpen = false; }
    onStorageOpenChanged: if (storageOpen) { weatherOpen = false; detailOpen = false; }
    onDetailOpenChanged: if (detailOpen) { weatherOpen = false; storageOpen = false; }
    MouseArea { anchors.fill: parent; z: 9; visible: base.cardOpen; onClicked: base.closeCards() }
    // without the wallpaper's blur the glass is see-through: keep the readout behind it from showing
    Rectangle {
        readonly property Item card: base.detailOpen ? detailCard : base.storageOpen ? storageCard : weatherCard
        z: 9; visible: base.cardOpen && !base.wallpaper && !base.bare
        x: card.x; y: card.y; width: card.width; height: card.height; radius: card.radius
        color: base.pal ? Qt.alpha(base.pal.glassBottom, 1) : "black"
    }
    WeatherCard {
        id: weatherCard
        z: 10
        x: Math.max(0, Math.min(base.width - width, base.cardX)); y: base.cardY
        sys: base.sys; pal: base.pal; wallpaper: base.wallpaper; bare: base.bare
        u: base.u; uiFont: base.uiFont; mono: base.mono
        open: base.weatherOpen
        onClosed: base.weatherOpen = false
    }
    DetailCard {
        id: detailCard
        z: 10
        x: Math.max(0, Math.min(base.width - width - 2 * base.u, base.detailX))
        y: Math.max(0, Math.min(base.height - height - base.bottomSpace, base.detailY))
        sys: base.sys; pal: base.pal; wallpaper: base.wallpaper; bare: base.bare
        u: base.u; uiFont: base.uiFont; mono: base.mono
        open: base.detailOpen
        onClosed: base.detailOpen = false
    }
    StorageCard {
        id: storageCard
        z: 10
        x: Math.max(0, Math.min(base.width - width, base.storageX))
        y: Math.max(0, Math.min(base.height - height - 2 * base.u, base.storageY))
        sys: base.sys; pal: base.pal; wallpaper: base.wallpaper; bare: base.bare
        u: base.u; uiFont: base.uiFont; mono: base.mono
        open: base.storageOpen
        onClosed: base.storageOpen = false
    }

    // a game's frame rate or, with no game, the local AI model's speed: shown with the GPU (Ai.js)
    readonly property var spot: Ai.spotlight(sys)

    // the CPU's power, to follow its clock speed (" · 62 W"), and the CPU and GPU together ("110 W");
    // both empty until setup/cpu-power.sh has made the CPU's reading available
    readonly property string cpuWatts: sys && isFinite(sys.cpuPower) ? " · " + Fmt.num(sys.cpuPower) + " W" : ""
    readonly property string totalWatts: sys && isFinite(sys.totalPower) ? Fmt.num(sys.totalPower) + " W" : ""

    // the time in the user's short format, without seconds ("3:34 PM" or "15:34")
    property string time: ""
    function updateTime() { time = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss/, "")); }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: parent.updateTime() }
}
