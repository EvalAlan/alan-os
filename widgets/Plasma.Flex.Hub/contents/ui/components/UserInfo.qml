import QtQuick
import org.kde.coreaddons 1.0 as KCoreAddons

QtObject {

    property string codeleng: ((Qt.locale().name)[0]+(Qt.locale().name)[1])

    property var kuser: KCoreAddons.KUser {
    }

    function capitalizeFirstLetter(string) {
        if (!string || string.length === 0) {
            return "";
        }
        return string.charAt(0).toUpperCase() + string.slice(1);
    }

    property string distroName: KCoreAddons.KOSRelease.prettyName
    readonly property string firstName: capitalizeFirstLetter((kuser.fullName.trim() || kuser.loginName).split(/\s+/)[0])
    readonly property string name: i18n("Hi") + " " + firstName
    property string urlAvatar: kuser.faceIconUrl

}
