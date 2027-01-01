import QtQuick
import QtQuick.Layouts
import "components" as Components
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    property var elements: Plasmoid.configuration.elements
    property var yElements: Plasmoid.configuration.yElements
    property var xElements: Plasmoid.configuration.xElements

    property bool activeWeather: false

    function closePopup() { expanded = false }

    property var weatherData: if (weatherLoader.item) weatherLoader.item

    Loader {
        id: weatherLoader
        active: activeWeather
        sourceComponent:  weatherDataRob
    }

    Component { id: weatherDataRob;    Components.WeatherData {} }

    compactRepresentation: MouseArea {
        id: compactRoot

        readonly property bool isVertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property int length: logoPlasmoid.width + 2 * Kirigami.Units.largeSpacing   // room beside the clock

        Layout.minimumWidth: isVertical ? 0 : length
        Layout.maximumWidth: isVertical ? Infinity : length
        Layout.minimumHeight: isVertical ? length : 0
        Layout.maximumHeight: isVertical ? length : Infinity

        property bool wasExpanded
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        Kirigami.Icon {
            id: logoPlasmoid
            width: 22
            height: 22
            source: Plasmoid.icon
            //isMask: true
            color: Kirigami.Theme.textColor
            anchors.centerIn: parent
        }
    }
    fullRepresentation: FullRepresentation {
    }
}

