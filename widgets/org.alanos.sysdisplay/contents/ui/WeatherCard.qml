import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import "Fmt.js" as Fmt

// The forecast, opened by clicking the weather in any style: the next 24 hours, or ten days.
// It closes with a click on the weather, on its × or anywhere outside it.
// bare (Floating type): thin light type on a soft dark haze, like the rest of that style.
Glass {
    id: card
    property var sys
    property real u: 19.2
    property string uiFont
    property string mono
    property bool open: false
    property int tab: 0                 // 0 hourly, 1 daily
    signal closed()

    // Floating type's text stays light in both light and dark mode
    readonly property color ink: bare ? "#f1f5f9" : pal.text
    readonly property color inkSoft: bare ? "#e2e8f0" : pal.subtext
    readonly property color track: bare ? "#33e2e8f0" : pal.track

    readonly property var hours: sys && sys.forecast ? sys.forecast.hours : []
    // without the fuller feed, the days Plasma's weather engine has
    readonly property var days: sys && sys.forecast && sys.forecast.days.length ? sys.forecast.days
                              : sys && sys.weather && sys.weather.outlook ? sys.weather.outlook : []
    readonly property bool loading: !!sys && sys.forecastState === "loading"

    visible: open
    width: 40 * u
    height: 23 * u
    radius: 1.25 * u
    onOpenChanged: if (open) { sys.refreshForecast(); refresh(); }
    Timer { interval: 60000; repeat: true; running: card.open; onTriggered: card.sys.refreshForecast() }

    function hourText(h) {
        const twelve = /ap/i.test(Qt.locale().timeFormat(Locale.ShortFormat));
        return twelve ? (h % 12 || 12) + (h < 12 ? " AM" : " PM") : (h < 10 ? "0" : "") + h + ":00";
    }

    component Tab: Rectangle {
        property int index
        property alias text: label.text
        readonly property bool current: card.tab === index
        implicitWidth: label.implicitWidth + 1.8 * card.u
        implicitHeight: 1.7 * card.u
        radius: height / 2
        color: card.bare ? "transparent" : current ? card.pal.accent : tabMouse.containsMouse ? card.track : "transparent"
        Text {
            id: label
            anchors.centerIn: parent
            color: card.bare ? card.inkSoft : parent.current ? "#0f172a" : card.ink
            opacity: card.bare && !parent.current && !tabMouse.containsMouse ? 0.65 : 1
            font.family: card.uiFont; font.pixelSize: (card.bare ? 0.65 : 0.8) * card.u; font.weight: card.bare ? Font.Normal : Font.Medium
            font.letterSpacing: card.bare ? 0.16 * card.u : 0
            font.capitalization: card.bare ? Font.AllUppercase : Font.MixedCase
        }
        // bare: a glowing line under the open tab instead of a filled pill
        Rectangle {
            visible: card.bare && parent.current
            anchors { left: label.left; right: label.right; top: label.bottom; topMargin: 0.3 * card.u }
            height: Math.max(1, 0.08 * card.u); color: card.pal.accent
            layer.enabled: visible
            layer.effect: Glow { color: card.pal.accent; shadowBlur: 0.3 }
        }
        MouseArea { id: tabMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.tab = parent.index }
    }

    // clicks on the card itself stay here instead of closing it
    MouseArea { anchors.fill: parent }

    Rectangle {
        visible: card.bare
        anchors { fill: parent; margins: -1.5 * card.u }
        radius: 4 * card.u
        color: Qt.rgba(0, 0, 0, 0.5)
        layer.enabled: visible
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64; autoPaddingEnabled: true }
    }

    ColumnLayout {
        layer.enabled: card.bare
        layer.effect: MultiEffect {
            shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.85; shadowBlur: 0.6
            shadowVerticalOffset: 0.1 * card.u; autoPaddingEnabled: true
        }
        anchors { fill: parent; margins: 1.2 * card.u }
        spacing: 0.8 * card.u

        RowLayout {
            Layout.fillWidth: true
            spacing: 0.4 * card.u
            Layout.leftMargin: card.bare ? -0.9 * card.u : 0      // no pill: line the label up with the rows below
            Tab { objectName: "hourlyTab"; index: 0; text: "Hourly" }
            Tab { objectName: "dailyTab"; index: 1; text: (card.days.length || 10) + " day" }
            Caption {
                Layout.fillWidth: true; Layout.leftMargin: card.u
                horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                pal: card.pal; color: card.inkSoft; size: 0.6 * card.u
                text: card.sys && card.sys.weather ? [card.sys.weather.place, "°F"].filter(x => x).join(" · ") : ""
            }
            Text {
                objectName: "closeCard"
                text: "×"; color: closeMouse.containsMouse ? card.ink : card.inkSoft
                font.family: card.uiFont; font.pixelSize: 1.5 * card.u; leftPadding: 0.5 * card.u
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.closed() }
            }
        }

        // hourly: two rows of twelve
        GridLayout {
            visible: card.tab === 0 && card.hours.length > 0
            Layout.fillWidth: true; Layout.fillHeight: true
            columns: 12
            columnSpacing: 0; rowSpacing: 0.6 * card.u
            Repeater {
                model: card.open && card.tab === 0 ? card.hours : []
                delegate: Item {
                    id: hour
                    required property var modelData
                    required property int index
                    objectName: "hour"
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    implicitHeight: hourColumn.implicitHeight
                    Column {
                        id: hourColumn
                        width: parent.width
                        spacing: 0.35 * card.u
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: hour.index === 0 ? "Now" : card.hourText(hour.modelData.hour)
                            color: hour.index === 0 ? card.pal.accent : card.inkSoft
                            font.family: card.uiFont; font.pixelSize: 0.72 * card.u
                        }
                        Kirigami.Icon { anchors.horizontalCenter: parent.horizontalCenter; source: hour.modelData.icon; width: 1.9 * card.u; height: width }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: Fmt.num(hour.modelData.temp) + "°"; color: card.ink; font.family: card.uiFont; font.pixelSize: (card.bare ? 1.4 : 1.15) * card.u; font.weight: card.bare ? Font.ExtraLight : Font.Light }
                        Value { anchors.horizontalCenter: parent.horizontalCenter; pal: card.pal; family: card.mono; size: 0.66 * card.u; color: hour.modelData.rain >= 20 ? card.pal.ram : card.inkSoft; text: Fmt.pct(hour.modelData.rain) }
                    }
                }
            }
        }

        // daily: one row each, the low and high on a bar across the whole period's range
        ColumnLayout {
            id: dayList
            visible: card.tab === 1 && card.days.length > 0
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 0
            readonly property var temps: [].concat.apply([], card.days.map(d => [d.low, d.high])).filter(t => isFinite(t))
            readonly property real coldest: temps.length ? Math.min.apply(null, temps) : 0
            readonly property real span: temps.length ? Math.max(1, Math.max.apply(null, temps) - coldest) : 1
            Repeater {
                model: card.open && card.tab === 1 ? card.days : []
                delegate: RowLayout {
                    id: dayRow
                    required property var modelData
                    objectName: "day"
                    Layout.fillWidth: true; Layout.fillHeight: true
                    spacing: 0.8 * card.u
                    Text { text: dayRow.modelData.day; color: card.ink; font.family: card.uiFont; font.pixelSize: 0.85 * card.u; font.weight: card.bare ? Font.Light : Font.Medium; Layout.preferredWidth: 4 * card.u }
                    Kirigami.Icon { source: dayRow.modelData.icon; Layout.preferredWidth: 1.5 * card.u; Layout.preferredHeight: 1.5 * card.u }
                    Text { text: dayRow.modelData.summary; color: card.inkSoft; elide: Text.ElideRight; font.family: card.uiFont; font.pixelSize: 0.75 * card.u; font.capitalization: Font.Capitalize; Layout.preferredWidth: 9 * card.u }
                    Value { pal: card.pal; family: card.mono; size: 0.7 * card.u; horizontalAlignment: Text.AlignRight; color: dayRow.modelData.rain >= 20 ? card.pal.ram : card.inkSoft; text: isFinite(dayRow.modelData.rain) ? Fmt.pct(dayRow.modelData.rain) : ""; Layout.preferredWidth: 2.4 * card.u }
                    Value { pal: card.pal; family: card.mono; size: 0.8 * card.u; horizontalAlignment: Text.AlignRight; color: card.inkSoft; text: isFinite(dayRow.modelData.low) ? Fmt.num(dayRow.modelData.low) + "°" : ""; Layout.preferredWidth: 2.4 * card.u }
                    Rectangle {
                        id: range
                        Layout.fillWidth: true; Layout.preferredHeight: card.bare ? Math.max(2, 0.16 * card.u) : 0.35 * card.u
                        radius: height / 2; color: card.track
                        readonly property real from: isFinite(dayRow.modelData.low) ? dayRow.modelData.low : dayRow.modelData.high
                        readonly property real to: isFinite(dayRow.modelData.high) ? dayRow.modelData.high : from
                        Rectangle {
                            visible: isFinite(range.from)
                            height: parent.height; radius: height / 2; color: card.bare ? card.inkSoft : card.pal.accent
                            width: Math.max(height, (range.to - range.from) / dayList.span * range.width)
                            x: isFinite(range.from) ? Math.min(range.width - width, (range.from - dayList.coldest) / dayList.span * range.width) : 0
                        }
                    }
                    Value { pal: card.pal; family: card.mono; size: 0.8 * card.u; text: isFinite(dayRow.modelData.high) ? Fmt.num(dayRow.modelData.high) + "°" : ""; Layout.preferredWidth: 2.4 * card.u }
                }
            }
        }

        // nothing to list yet, or at all
        Text {
            objectName: "cardMessage"
            visible: card.tab === 0 ? !card.hours.length : !card.days.length
            Layout.fillWidth: true; Layout.fillHeight: true
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
            color: card.inkSoft; font.family: card.uiFont; font.pixelSize: 0.9 * card.u
            text: card.loading ? "Loading the forecast…"
                : card.sys && card.sys.forecastState === "none" && card.tab === 0 ? "This weather station has no hourly forecast. Stations from BBC Weather do."
                : "The forecast couldn't be loaded. It will try again in a minute."
        }
    }
}
