import QtQuick
import QtQuick.Layouts
import "Fmt.js" as Fmt

// A titled block: caption on the left, a value on the right (with an optional temperature
// coloured by heat), then its content stacked below.
ColumnLayout {
    id: sec
    property string title
    property string detail: ""
    property real rightTemp: NaN
    property bool showTemp: !isNaN(rightTemp) || detail.endsWith("· ")
    property var pal
    property real u: 19.2
    property string mono: ""
    default property alias content: body.data
    property bool clickable: false
    signal tapped()
    Clickable { target: sec; enabled: sec.clickable; onTapped: sec.tapped() }
    Layout.fillWidth: true
    spacing: 0.45 * u

    RowLayout {
        Layout.fillWidth: true
        Caption { pal: sec.pal; size: 0.6 * sec.u; text: sec.title }
        Item { Layout.fillWidth: true }
        // styled, so a detail can colour a legend ("↓" in the graph's colour)
        Value { pal: sec.pal; family: sec.mono; size: 0.82 * sec.u; text: sec.detail; textFormat: Text.StyledText }
        Value {
            visible: sec.showTemp
            pal: sec.pal; family: sec.mono; size: 0.82 * sec.u
            text: Fmt.temp(sec.rightTemp)
            color: Fmt.tempColor(sec.rightTemp, sec.pal.subtext, sec.pal.warn, sec.pal.hot)
        }
    }
    ColumnLayout { id: body; Layout.fillWidth: true; spacing: 0.45 * sec.u }
}
