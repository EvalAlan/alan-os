import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Style")
        icon: "preferences-desktop-theme"
        source: "ConfigStyle.qml"
    }
}
