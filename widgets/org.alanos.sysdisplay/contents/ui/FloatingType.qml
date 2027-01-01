import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "Fmt.js" as Fmt
import org.kde.kirigami as Kirigami

// Style 3: no panels. Thin type and glowing graphs straight on the wallpaper, with a soft
// shadow so it reads on any image. Text stays light in both light and dark mode.
StyleBase {
    id: s
    readonly property color ink: "#f1f5f9"
    readonly property color inkSoft: "#e2e8f0"
    cardX: content.x - weatherCard.width - 3 * u       // the forecast opens beside the readout
    cardY: content.y
    cardsBeside: true
    bare: true
    storageX: cardX
    storageY: content.y + content.height - storageCard.height

    component Line: ColumnLayout {
        id: line
        property string label
        property string value
        property string unit: ""
        property string sub
        property var history: []
        property var history2: []           // a second, unfilled line on the same scale (upload)
        property color color2: s.pal.warn
        property real peak: 100
        property real peak2: -1             // the second line's scale: -1 = the same as the first, 0 = its own
        property color color: s.pal.accent
        property color valueColor: s.ink
        property bool filled: true
        // small lines under the graph, [left, right] each: what a game or model is, then a model's details
        property var notes: []
        Layout.fillWidth: true
        Layout.bottomMargin: 1.6 * s.u
        spacing: 0.5 * s.u
        RowLayout {
            Layout.fillWidth: true
            spacing: 0
            Caption { size: 0.6 * s.u; color: s.inkSoft; text: line.label; Layout.preferredWidth: 4.5 * s.u; Layout.alignment: Qt.AlignBaseline }
            Text { id: big; text: line.value; color: line.valueColor; font.family: s.uiFont; font.pixelSize: 2.4 * s.u; font.weight: Font.ExtraLight; Layout.alignment: Qt.AlignBaseline }
            Text { text: line.unit; color: s.inkSoft; font.family: s.uiFont; font.pixelSize: 1 * s.u; font.weight: Font.Light; leftPadding: 0.25 * s.u; Layout.alignment: Qt.AlignBaseline }
            Item { Layout.fillWidth: true }
            Text { text: line.sub; color: s.inkSoft; textFormat: Text.StyledText; font.family: s.mono; font.pixelSize: 0.75 * s.u; Layout.alignment: Qt.AlignBaseline }
        }
        Item {
            Layout.fillWidth: true; Layout.preferredHeight: 1.7 * s.u
            HistoryGraph { anchors.fill: parent; values: line.history; maxValue: line.peak; color: line.color; lineWidth: 1.3; filled: line.filled }
            HistoryGraph { anchors.fill: parent; visible: line.history2.length > 0; values: line.history2; maxValue: line.peak2 >= 0 ? line.peak2 : line.peak; color: line.color2; lineWidth: 1.1; filled: false }
        }
        ColumnLayout {
            visible: line.notes.length > 0
            Layout.fillWidth: true
            spacing: 0
            Repeater {
                model: line.notes
                delegate: RowLayout {
                    id: noteRow
                    required property var modelData
                    required property int index
                    readonly property color ink: index ? s.inkSoft : line.color2
                    Layout.fillWidth: true
                    spacing: 0.6 * s.u
                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: noteRow.modelData[0]; color: noteRow.ink; font.family: s.mono; font.pixelSize: 0.7 * s.u }
                    Text { text: noteRow.modelData[1]; color: noteRow.ink; font.family: s.mono; font.pixelSize: 0.7 * s.u }
                }
            }
        }
    }

    // A soft dark haze behind the readout, fading into the wallpaper at its edges, so the
    // thin type reads on a bright or busy image without a visible panel.
    Rectangle {
        anchors { fill: content; margins: -3.5 * s.u }
        radius: 4 * s.u
        color: Qt.rgba(0, 0, 0, 0.42)
        layer.enabled: true
        layer.effect: MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64; autoPaddingEnabled: true }
    }

    Item {
        id: content
        anchors { top: parent.top; right: parent.right; topMargin: 4 * s.u; rightMargin: 3 * s.u }
        width: 24 * s.u
        height: col.implicitHeight

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.85
            shadowBlur: 0.6
            shadowVerticalOffset: 0.1 * s.u
            autoPaddingEnabled: true
        }

        ColumnLayout {
            id: col
            width: parent.width
            spacing: 0

            Text {
                Layout.alignment: Qt.AlignRight
                text: s.time; color: s.ink
                font.family: s.uiFont; font.pixelSize: 5.5 * s.u; font.weight: Font.Thin
            }
            Text {
                Layout.alignment: Qt.AlignRight
                // read again each time the clock changes, so it turns over at midnight
                text: s.time ? Qt.formatDate(new Date(), "dddd, MMMM d") : ""
                color: s.ink; font.family: s.uiFont; font.pixelSize: 1.05 * s.u; font.weight: Font.Light
                font.letterSpacing: 0.05 * s.u
            }
            // the weather (from the tray weather widget's station), in the date's thin type
            RowLayout {
                objectName: "weather"
                Clickable { onTapped: s.weatherOpen = !s.weatherOpen }
                visible: s.hasWeather
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: 0.3 * s.u
                spacing: 0.5 * s.u
                Kirigami.Icon { source: s.wx.icon; Layout.preferredWidth: 1.4 * s.u; Layout.preferredHeight: 1.4 * s.u }
                Text { text: Fmt.num(s.wx.temp) + "°F"; color: s.ink; font.family: s.uiFont; font.pixelSize: 1.05 * s.u; font.weight: Font.Light }
                Text { text: [s.wx.condition, s.wx.wind, s.wx.place].filter(x => x).join(" · "); color: s.inkSoft; font.family: s.uiFont; font.pixelSize: 0.8 * s.u; font.weight: Font.Light }
            }
            Caption {
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: 0.4 * s.u
                Layout.bottomMargin: 2.2 * s.u
                size: 0.55 * s.u; color: s.inkSoft; font.letterSpacing: 0.25 * s.u
                text: [s.sys.hostname, s.sys.osName, "up " + Fmt.duration(s.sys.uptime), s.totalWatts ? "CPU+GPU " + s.totalWatts : ""].filter(x => x).join(" · ")
            }
            Line {
                id: cpuLine
                Clickable { onTapped: s.openDetail("cpu", cpuLine) }
                label: "CPU"; value: Fmt.num(s.sys.cpuUsage); unit: "%"
                sub: Fmt.num(s.sys.cpuFreqGHz, 1) + " GHz" + s.cpuWatts + " · " + Fmt.tempMark(s.sys.cpuTemp, s.pal.warn, s.pal.hot)
                history: s.sys.cpuHistory; color: s.pal.accent
            }
            Line {
                id: gpuLine
                Clickable { onTapped: s.openDetail("gpu", gpuLine) }
                label: "GPU"; value: Fmt.num(s.sys.gpuUsage); unit: "%"
                // while a game is drawing, its frame rate leads and its line joins the graph;
                // with no game, a local AI model's speed
                sub: (s.spot ? "<font color='" + s.pal.accent + "'>" + s.spot.value + " " + s.spot.unit + "</font> · " : "") + Fmt.num(s.sys.gpuPower) + " W · " + Fmt.tempMark(s.sys.gpuTemp, s.pal.warn, s.pal.hot) + " · " + Fmt.bytes(s.sys.vramUsed)
                history: s.sys.gpuHistory; color: s.pal.gpu
                history2: s.spot ? s.spot.history : []; color2: s.pal.accent; peak2: 0
                notes: s.spot ? [[s.spot.title, s.spot.sub], [s.spot.quant, s.spot.ctx]].filter(n => n[0] || n[1]) : []
            }
            Line {
                id: memoryLine
                Clickable { onTapped: s.openDetail("memory", memoryLine) }
                label: "RAM"; value: Fmt.bytes(s.sys.memUsed).split(" ")[0]; unit: Fmt.bytes(s.sys.memUsed).split(" ")[1] || ""
                sub: "of " + Fmt.bytes(s.sys.memTotal) + " · swap " + Fmt.bytes(s.sys.swapUsed)
                history: s.sys.memHistory; color: s.pal.ram
            }
            Line {
                id: net
                Clickable { onTapped: s.openDetail("network", net) }
                label: "NET"; value: Fmt.rateParts(s.sys.netDown).value; unit: Fmt.rateParts(s.sys.netDown).unit
                // the arrows are the legend for the two lines below
                sub: "<font color='" + s.pal.accent + "'>↓</font> down · <font color='" + s.pal.warn + "'>↑</font> " + Fmt.rate(s.sys.netUp)
                history: s.sys.downHistory; history2: s.sys.upHistory; color: s.pal.accent
                peak: Fmt.netScale(s.sys.downHistory, s.sys.upHistory)
            }
            Repeater {
                model: s.sys.disks
                delegate: RowLayout {
                    required property var modelData
                    objectName: "drive"
                    Clickable { onTapped: s.openStorage(modelData.mount) }
                    Layout.fillWidth: true
                    Layout.bottomMargin: 0.4 * s.u
                    spacing: 0
                    Caption { text: modelData.name; color: s.inkSoft; size: 0.6 * s.u; Layout.preferredWidth: 4.5 * s.u }
                    Meter {
                        Layout.fillWidth: true; Layout.preferredHeight: Math.max(2, 0.16 * s.u)
                        value: modelData.percent
                        color: Fmt.fillColor(modelData.percent, s.inkSoft, s.pal.warn)
                        track: "#33e2e8f0"
                    }
                    Text { text: Fmt.pct(modelData.percent); color: s.inkSoft; font.family: s.mono; font.pixelSize: 0.75 * s.u; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 2.6 * s.u }
                    // the drive's temperature; blank for a mount whose drive has none (encrypted, network)
                    Text {
                        readonly property var temp: s.sys.diskTemp(parent.modelData.disk)
                        text: temp ? Fmt.temp(temp.value) : ""
                        color: temp ? Fmt.tempColor(temp.value, s.inkSoft, s.pal.warn, s.pal.hot, temp.warn, temp.hot) : s.inkSoft
                        font.family: s.mono; font.pixelSize: 0.75 * s.u
                        horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 2.4 * s.u
                    }
                }
            }
        }
    }
}
