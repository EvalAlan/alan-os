import QtQuick
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.workspace.dbus as DBus
import "../js/version.js" as Version

// Brightness (as a percentage) and Night Light for Plasma 6.4 and later.
Item {
    id: root

    // Set this to change the brightness of every display that supports it.
    property int realValueSlider: 0
    readonly property var screens: displayModelConnections.screenBrightnessInfo
    readonly property var mainScreen: screens.length ? screens[0] : null
    readonly property int valueSlider: mainScreen ? Version.percent(mainScreen.brightness, mainScreen.maxBrightness) : 0
    readonly property int maxSlider: 100
    readonly property int brightnessMin: 1

    readonly property bool nightLightOn: Boolean(nightLightControl.properties.running)
                                         && !Boolean(nightLightControl.properties.inhibited)

    signal nightMode

    ScreenBrightnessControl { id: screenBrightnessControl }

    Connections {
        id: displayModelConnections
        target: screenBrightnessControl.displays
        property var screenBrightnessInfo: []

        function update() {
            const [nameRole, brightnessRole, maxRole] = ["displayName", "brightness", "maxBrightness"].map(
                roleName => target.KItemModels.KRoleNames.role(roleName));
            screenBrightnessInfo = [...Array(target.rowCount()).keys()].map(i => {
                const index = target.index(i, 0);
                return {
                    displayName: target.data(index, nameRole),
                    brightness: target.data(index, brightnessRole),
                    maxBrightness: target.data(index, maxRole)
                };
            });
        }
        function onDataChanged() { update(); }
        function onModelReset() { update(); }
        function onRowsInserted() { update(); }
        function onRowsMoved() { update(); }
        function onRowsRemoved() { update(); }
    }

    onRealValueSliderChanged: screens.forEach(s =>
        screenBrightnessControl.setBrightness(s.displayName, Version.fromPercent(realValueSlider, s.maxBrightness)))

    DBus.Properties {
        id: nightLightControl
        busType: DBus.BusType.Session
        service: "org.kde.KWin.NightLight"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"
    }

    onNightMode: NightLightInhibitor.toggleInhibition()
}
