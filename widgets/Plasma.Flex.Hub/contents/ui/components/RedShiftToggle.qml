import QtQuick
import "../lib" as Lib
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
//import org.kde.plasma.private.brightnesscontrolplugin

Item {
    property bool mouseAreaActive:  false
    // what KWin is doing now, not a saved guess
    readonly property bool nightLight: nightSchedule.available ? nightSchedule.warm : (control ? control.nightLightOn : false)

    Lib.Card {
        width: parent.width
        height:parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            title: i18n("Night Light")
            itemIcon: nightLight ? "redshift-status-on" : "redshift-status-off"
            onIconClicked: nightSchedule.available ? nightSchedule.toggle() : (control && control.nightMode())
        }
    }
}
