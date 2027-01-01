import QtQuick
import QtQuick.Layouts
import "Fmt.js" as Fmt
import org.kde.kirigami as Kirigami

// Style 1: one frosted glass column down the right side; the wallpaper stays the star.
StyleBase {
    id: s
    readonly property real fs: 0.72 * u        // body text size
    cardX: card.x - weatherCard.width - u      // the forecast opens beside the column
    cardY: card.y
    cardsBeside: true
    storageX: card.x - storageCard.width - u
    storageY: card.y + card.height - storageCard.height

    Glass {
        id: card
        wallpaper: s.wallpaper
        pal: s.pal
        radius: 1.25 * s.u
        anchors { top: parent.top; right: parent.right; bottom: parent.bottom; topMargin: 3 * s.u; rightMargin: 2 * s.u; bottomMargin: s.bottomSpace }
        width: 22 * s.u

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1.6 * s.u
            spacing: 0.7 * s.u      // tight enough for at least five top processes

            // clock and system
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0.3 * s.u
                    Text {
                        color: s.pal.text; font.pixelSize: 2.3 * s.u; font.weight: Font.ExtraLight; font.family: s.uiFont
                        text: s.time
                    }
                    // with a power total, that takes the names' place (there isn't room for both).
                    // Trails off if it must: at full width it would push every row past the card's padding
                    Caption { Layout.fillWidth: true; elide: Text.ElideRight; pal: s.pal; size: 0.55 * s.u; text: (s.totalWatts ? ["CPU+GPU " + s.totalWatts] : [s.sys.hostname, s.sys.osName]).concat("up " + Fmt.duration(s.sys.uptime)).filter(x => x).join(" · ") }
                }
                // the weather beside the clock (from the tray weather widget's station): it uses the
                // row's empty right side, so the column keeps room for the top processes
                ColumnLayout {
                    objectName: "weather"
                    Clickable { onTapped: s.weatherOpen = !s.weatherOpen }
                    visible: s.hasWeather
                    Layout.alignment: Qt.AlignTop
                    spacing: 0.2 * s.u
                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: 0.4 * s.u
                        Kirigami.Icon { source: s.wx.icon; Layout.preferredWidth: 1.6 * s.u; Layout.preferredHeight: 1.6 * s.u }
                        Text { text: Fmt.num(s.wx.temp) + "°F"; color: s.pal.text; font.family: s.uiFont; font.pixelSize: 1.5 * s.u; font.weight: Font.ExtraLight }
                    }
                    Caption { visible: s.wx.wind !== ""; Layout.alignment: Qt.AlignRight; pal: s.pal; size: 0.55 * s.u; text: s.wx.wind }
                    // the town, on its own line so a long name can't push the card wider
                    Caption {
                        visible: s.wx.place !== ""
                        Layout.alignment: Qt.AlignRight; Layout.maximumWidth: 8 * s.u
                        pal: s.pal; size: 0.5 * s.u; elide: Text.ElideRight; text: s.wx.place
                    }
                }
                Caption { visible: !s.hasWeather; pal: s.pal; size: 0.6 * s.u; color: s.pal.accent; text: "● live"; Layout.alignment: Qt.AlignBottom }
            }

            // three rings
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 0.1 * s.u
                spacing: 1 * s.u
                Item { Layout.fillWidth: true }
                Ring { Clickable { onTapped: s.openDetail("cpu", cpuSection) } Layout.preferredWidth: 4.6 * s.u; Layout.preferredHeight: 4.6 * s.u; Layout.alignment: Qt.AlignHCenter; value: s.sys.cpuUsage; color: s.pal.accent; track: s.pal.track; big: Fmt.pct(s.sys.cpuUsage); small: "CPU"; textColor: s.pal.text; subColor: s.pal.subtext; fontFamily: s.uiFont }
                Ring { Clickable { onTapped: s.openDetail("gpu", gpuSection) } Layout.preferredWidth: 4.6 * s.u; Layout.preferredHeight: 4.6 * s.u; Layout.alignment: Qt.AlignHCenter; value: s.sys.gpuUsage; color: s.pal.gpu; track: s.pal.track; big: Fmt.pct(s.sys.gpuUsage); small: "GPU"; textColor: s.pal.text; subColor: s.pal.subtext; fontFamily: s.uiFont }
                Ring { Clickable { onTapped: s.openDetail("memory", memorySection) } Layout.preferredWidth: 4.6 * s.u; Layout.preferredHeight: 4.6 * s.u; Layout.alignment: Qt.AlignHCenter; value: s.sys.memPercent; color: s.pal.ram; track: s.pal.track; big: Fmt.pct(s.sys.memPercent); small: "RAM"; textColor: s.pal.text; subColor: s.pal.subtext; fontFamily: s.uiFont }
                Item { Layout.fillWidth: true }
            }

            // CPU
            Section {
                id: cpuSection; clickable: true; onTapped: s.openDetail("cpu", cpuSection)
                title: "CPU"; pal: s.pal; u: s.u; mono: s.mono
                detail: Fmt.num(s.sys.cpuFreqGHz, 1) + " GHz" + s.cpuWatts + " · "
                rightTemp: s.sys.cpuTemp
                CoreBars { Layout.fillWidth: true; Layout.preferredHeight: 2.3 * s.u; values: s.sys.cores; color: s.pal.accent; warn: s.pal.warn; track: s.pal.track }
                HistoryGraph { Layout.fillWidth: true; Layout.preferredHeight: 1.8 * s.u; gridLines: 1; gridColor: s.pal.track; values: s.sys.cpuHistory; color: s.pal.accent }
            }

            // GPU
            Section {
                id: gpuSection; clickable: true; onTapped: s.openDetail("gpu", gpuSection)
                title: "GPU"; pal: s.pal; u: s.u; mono: s.mono
                // while a game is drawing, its frame rate leads (in the colour of its line below);
                // with no game, a local AI model's speed
                detail: (s.spot ? "<font color='" + s.pal.accent + "'>" + s.spot.value + " " + s.spot.unit + "</font> · " : "") + Fmt.num(s.sys.gpuPower, 0) + " W · "
                rightTemp: s.sys.gpuTemp
                Item {
                    id: gpuGraph
                    // a model's second line of details takes a little of the graph, not a top process
                    readonly property bool modelLine: !!s.spot && (s.spot.quant !== "" || s.spot.ctx !== "")
                    Layout.fillWidth: true; Layout.preferredHeight: (modelLine ? 1.4 : 1.8) * s.u
                    HistoryGraph { anchors.fill: parent; gridLines: 1; gridColor: s.pal.track; values: s.sys.gpuHistory; color: s.pal.gpu }
                    // the game's frame rate (or the model's speed), on its own scale
                    HistoryGraph { anchors.fill: parent; visible: !!s.spot; values: s.spot ? s.spot.history : []; maxValue: 0; filled: false; color: s.pal.accent }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.subtext; text: "VRAM " + Fmt.bytes(s.sys.vramUsed) + " / " + Fmt.bytes(s.sys.vramTotal) }
                    Item { Layout.fillWidth: true }
                    Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.subtext; text: "fan " + Fmt.fan(s.sys.gpuFan) }
                    Item { Layout.fillWidth: true }
                    Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; color: Fmt.tempColor(s.sys.gpuJunction, s.pal.subtext, s.pal.warn, s.pal.hot); text: "jct " + Fmt.temp(s.sys.gpuJunction) }
                }
                // what the rate belongs to: the game, or the model and how it's doing, then the
                // model's quantization and context (one line can't hold them all)
                ColumnLayout {
                    visible: !!s.spot
                    Layout.fillWidth: true
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0.6 * s.u
                        Value { Layout.fillWidth: true; elide: Text.ElideRight; pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.accent; text: s.spot ? s.spot.title : "" }
                        Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.accent; text: s.spot ? s.spot.sub : "" }
                    }
                    RowLayout {
                        visible: gpuGraph.modelLine
                        Layout.fillWidth: true
                        spacing: 0.6 * s.u
                        Value { Layout.fillWidth: true; elide: Text.ElideRight; pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.subtext; text: s.spot ? s.spot.quant : "" }
                        Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.subtext; text: s.spot ? s.spot.ctx : "" }
                    }
                }
            }

            // memory
            Section {
                id: memorySection; clickable: true; onTapped: s.openDetail("memory", memorySection)
                title: "Memory"; pal: s.pal; u: s.u; mono: s.mono
                detail: Fmt.bytes(s.sys.memUsed) + " / " + Fmt.bytes(s.sys.memTotal)
                Meter { Layout.fillWidth: true; Layout.preferredHeight: 0.35 * s.u; value: s.sys.memPercent; color: Fmt.fillColor(s.sys.memPercent, s.pal.ram, s.pal.warn); track: s.pal.track }
            }

            // disks
            Section {
                title: "Disks"; pal: s.pal; u: s.u; mono: s.mono
                detail: Fmt.readWrite(s.sys.diskRead, s.sys.diskWrite, s.pal.text, s.pal.subtext)
                Repeater {
                    model: s.sys.disks
                    delegate: RowLayout {
                        id: diskRow
                        required property var modelData
                        objectName: "drive"
                        Clickable { onTapped: s.openStorage(diskRow.modelData.mount) }
                        readonly property var temp: s.sys.diskTemp(modelData.disk)
                        Layout.fillWidth: true
                        spacing: 0.6 * s.u
                        Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; text: modelData.name; elide: Text.ElideRight; Layout.preferredWidth: 5 * s.u }
                        Meter { Layout.fillWidth: true; Layout.preferredHeight: 0.35 * s.u; value: modelData.percent; color: Fmt.fillColor(modelData.percent, s.pal.accent, s.pal.warn); track: s.pal.track }
                        Value { pal: s.pal; family: s.mono; size: 0.68 * s.u; color: s.pal.subtext; text: Fmt.bytes(modelData.used); horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 4 * s.u }
                        // the drive's temperature; blank for a mount whose drive has none (encrypted, network)
                        Value {
                            pal: s.pal; family: s.mono; size: 0.68 * s.u
                            text: diskRow.temp ? Fmt.temp(diskRow.temp.value) : ""
                            color: diskRow.temp ? Fmt.tempColor(diskRow.temp.value, s.pal.subtext, s.pal.warn, s.pal.hot, diskRow.temp.warn, diskRow.temp.hot) : s.pal.subtext
                            horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 2.4 * s.u
                        }
                    }
                }
            }

            // network
            Section {
                id: networkSection; clickable: true; onTapped: s.openDetail("network", networkSection)
                title: "Network"; pal: s.pal; u: s.u; mono: s.mono
                // arrows in the colours of the two lines below: they are the legend
                detail: "<font color='" + s.pal.accent + "'>↓</font> " + side(s.sys.netDown) + " · <font color='" + s.pal.warn + "'>↑</font> " + side(s.sys.netUp)
                function side(v) { return "<font color='" + (Fmt.busy(v, Fmt.BUSY_NET) ? s.pal.text : s.pal.subtext) + "'>" + Fmt.rate(v) + "</font>"; }
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 1.8 * s.u
                    readonly property real peak: Fmt.netScale(s.sys.downHistory, s.sys.upHistory)
                    HistoryGraph { anchors.fill: parent; values: s.sys.downHistory; maxValue: parent.peak; color: s.pal.accent; gridLines: 1; gridColor: s.pal.track }
                    HistoryGraph { anchors.fill: parent; values: s.sys.upHistory; maxValue: parent.peak; color: s.pal.warn; filled: false }
                }
            }

            // processes
            Section {
                id: processesSection; clickable: true; onTapped: s.openDetail("processes", processesSection)
                title: "Top processes"; pal: s.pal; u: s.u; mono: s.mono
                detail: "cpu · mem"
                Layout.fillHeight: true
                ProcessList { Layout.fillWidth: true; Layout.fillHeight: true; clip: true; rows: s.sys.processes; pal: s.pal; mono: s.mono; fontSize: 0.72 * s.u }
            }
        }
    }
}
