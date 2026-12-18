import QtQuick
import org.kde.kirigami as Kirigami

// What every style gets from main.qml, plus the shared size unit: u = 1% of the width,
// the same unit as the mockups (1cqw).
Item {
    property var sys
    property var pal
    property Item wallpaper: null
    readonly property real u: width / 100
    readonly property string uiFont: Kirigami.Theme.defaultFont.family
    readonly property string mono: Kirigami.Theme.fixedWidthFont.family

    // the time in the user's short format, without seconds ("3:34 PM" or "15:34")
    property string time: ""
    function updateTime() { time = Qt.formatTime(new Date(), Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss/, "")); }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: parent.updateTime() }
}
