import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property string cfg_style
    property string cfg_styleDefault
    property alias cfg_dockSpace: dockSpace.checked
    property bool cfg_dockSpaceDefault
    property alias cfg_alerts: alerts.checked
    property bool cfg_alertsDefault

    readonly property var styles: [
        { id: "column", name: i18n("Glass column"), text: i18n("One frosted glass column down the right side; the wallpaper stays the star.") },
        { id: "panel", name: i18n("Instrument panel"), text: i18n("The whole screen becomes a dashboard of glass tiles, with the most detail.") },
        { id: "floating", name: i18n("Floating type"), text: i18n("No panels: thin type and glowing graphs straight on the wallpaper.") },
        { id: "floatingpanel", name: i18n("Floating panel"), text: i18n("Everything on the Instrument panel, without the glass: thin type and graphs across the whole screen.") }
    ]

    Kirigami.FormLayout {
        QQC2.ButtonGroup { id: group }
        Repeater {
            model: styles
            delegate: ColumnLayout {
                Kirigami.FormData.label: index === 0 ? i18n("Style:") : ""
                spacing: 0
                QQC2.RadioButton {
                    text: modelData.name
                    checked: cfg_style === modelData.id
                    QQC2.ButtonGroup.group: group
                    onToggled: if (checked) cfg_style = modelData.id
                }
                QQC2.Label {
                    Layout.leftMargin: Kirigami.Units.gridUnit * 1.6
                    Layout.bottomMargin: Kirigami.Units.smallSpacing * 2
                    text: modelData.text
                    opacity: 0.7
                    wrapMode: Text.WordWrap
                    Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                }
            }
        }
        QQC2.CheckBox {
            id: dockSpace
            Kirigami.FormData.label: i18n("Bottom edge:")
            text: i18n("Leave room for a dock")
        }
        QQC2.Label {
            Layout.leftMargin: Kirigami.Units.gridUnit * 1.6
            text: i18n("Turn this off when the dock is on another screen: Glass column and both panels then use the full height.")
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }
        QQC2.CheckBox {
            id: alerts
            Kirigami.FormData.label: i18n("Alerts:")
            text: i18n("Tell me when a part stays too hot or a drive is nearly full")
        }
    }
}
