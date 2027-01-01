import QtQuick
import "../lib" as Lib
import org.kde.plasma.plasmoid 2.0
import org.kde.kirigami as Kirigami

Item {

    property bool mouseAreaActive:  false

    // read from the colours on screen, so it's right at login and after any switch
    readonly property color background: Kirigami.Theme.backgroundColor
    readonly property bool isDark: 0.299 * background.r + 0.587 * background.g + 0.114 * background.b < 0.5
    readonly property string theme: isDark ? Plasmoid.configuration.lightTheme : Plasmoid.configuration.darkTheme
    property string command: "plasma-apply-lookandfeel -a " + theme

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            bashExe: true
            cmd: command
            title: i18n("Dark Mode")
            itemIcon: "edit-select-invert"
        }
    }
}
