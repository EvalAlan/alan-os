import QtQuick
import "../lib" as Lib

Item {

    property bool mouseAreaActive:  false

    Lib.Card {
        width: parent.width
        height: parent.height

        Lib.MiniButton {
            width: parent.width
            height: parent.height
            // close this popup, then let Spectacle ask for an area and save it
            bashExe: true
            exeDual: true
            onIconClicked: closePopup()
            cmd: "sh -c 'sleep 0.4; exec spectacle -b -r'"
            title: i18n("Screenshot")
            itemIcon: "camera-photo-symbolic"
        }
    }
}
