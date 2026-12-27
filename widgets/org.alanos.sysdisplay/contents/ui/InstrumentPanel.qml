import QtQuick
import QtQuick.Layouts
import "Fmt.js" as Fmt
import org.kde.kirigami as Kirigami
import "Temps.js" as Temps

// Style 2: the whole screen becomes a dashboard of glass tiles, with the most detail:
// every temperature the kernel reports runs along the bottom.
StyleBase {
    id: s
    readonly property real gap: 1 * u
    // the forecast opens under the header strip, below the weather
    cardX: header.x + board.x + weatherRow.x - u
    cardY: board.y + header.height + 0.4 * u

    component Tile: Glass {
        wallpaper: s.wallpaper
        pal: s.pal
        radius: 1.25 * s.u
        Layout.fillWidth: true
        Layout.fillHeight: true
    }
    component Head: RowLayout {
        property string title
        property string detail: ""
        Layout.fillWidth: true
        Caption { pal: s.pal; size: 0.6 * s.u; text: parent.title }
        Item { Layout.fillWidth: true }
        Value { pal: s.pal; family: s.mono; size: 0.82 * s.u; text: parent.detail }
    }
    component Big: Column {
        property string value
        property string unit: ""
        property string sub: ""
        property color valueColor: s.pal.text
        property color subColor: s.pal.subtext
        Row {
            Text { text: parent.parent.value; color: parent.parent.valueColor; font.family: s.uiFont; font.pixelSize: 2.8 * s.u; font.weight: Font.ExtraLight }
            Text { text: parent.parent.unit; color: s.pal.subtext; font.family: s.uiFont; font.pixelSize: 1.1 * s.u; anchors.baseline: parent.children[0].baseline }
        }
        Caption { pal: s.pal; size: 0.6 * s.u; text: parent.sub; color: parent.subColor; topPadding: 0.3 * s.u }
    }
    component Pair: Text {
        property string label
        property string value
        textFormat: Text.StyledText
        text: label + " <b>" + value + "</b>"
        color: s.pal.subtext
        font.family: s.mono
        font.pixelSize: 0.72 * s.u
    }

    // the rest of a tile: a history with quarter gridlines, its title and peak and average
    component Trend: ColumnLayout {
        property string title
        property var values: []
        property color color: s.pal.accent
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: 0.6 * s.u
        spacing: 0.3 * s.u
        RowLayout {
            Layout.fillWidth: true
            Caption { pal: s.pal; size: 0.55 * s.u; text: parent.parent.title }
            Item { Layout.fillWidth: true }
            Value { pal: s.pal; family: s.mono; size: 0.62 * s.u; color: s.pal.subtext; text: Fmt.peakAvg(parent.parent.values) }
        }
        HistoryGraph {
            Layout.fillWidth: true; Layout.fillHeight: true
            values: parent.values; color: parent.color
            gridLines: 3; gridColor: s.pal.track
        }
    }

    // one temperature: name, value coloured by heat, and a bar from 20 °C to 10° past its red limit
    component TempCell: ColumnLayout {
        required property var modelData
        spacing: 0.25 * s.u
        Layout.preferredWidth: 6 * s.u
        Layout.minimumWidth: 4 * s.u     // with many sensors, cells narrow to keep the history in the tile
        Layout.fillWidth: false     // the meter inside would otherwise widen every cell
        Layout.alignment: Qt.AlignTop
        Caption { pal: s.pal; size: 0.55 * s.u; text: modelData.name; elide: Text.ElideRight; Layout.fillWidth: true }
        Text {
            text: Fmt.num(modelData.value) + "°"
            color: Fmt.tempColor(modelData.value, s.pal.text, s.pal.warn, s.pal.hot, modelData.warn, modelData.hot)
            font.family: s.uiFont; font.pixelSize: 1.9 * s.u; font.weight: Font.ExtraLight
        }
        Meter {
            Layout.fillWidth: true; Layout.preferredHeight: 0.3 * s.u
            value: (modelData.value - 20) / (modelData.hot + 10 - 20) * 100
            color: Fmt.tempColor(modelData.value, s.pal.accent, s.pal.warn, s.pal.hot, modelData.warn, modelData.hot)
            track: s.pal.track
        }
    }

    GridLayout {
        id: board
        anchors { fill: parent; topMargin: 3 * s.u; leftMargin: 2 * s.u; rightMargin: 2 * s.u; bottomMargin: s.bottomSpace }
        columns: 4
        rowSpacing: s.gap
        columnSpacing: s.gap

        // header strip
        Tile {
            id: header
            Layout.columnSpan: 4
            Layout.fillHeight: false
            Layout.preferredHeight: 4.2 * s.u
            RowLayout {
                anchors { fill: parent; leftMargin: 1.4 * s.u; rightMargin: 1.4 * s.u }
                spacing: 2 * s.u
                Text { text: s.time; color: s.pal.text; font.family: s.uiFont; font.pixelSize: 2.4 * s.u; font.weight: Font.ExtraLight }
                // host, OS and kernel: the one part of the strip that gives way when it's short of room
                // (wide monospace fonts, long uptimes), trailing off instead of pushing the status out
                ColumnLayout {
                    spacing: 0
                    Layout.fillWidth: true
                    Layout.minimumWidth: 6 * s.u
                    Layout.maximumWidth: implicitWidth
                    Text { text: s.sys.hostname; color: s.pal.text; font.family: s.uiFont; font.pixelSize: 1 * s.u; font.weight: Font.Medium; font.capitalization: Font.Capitalize }
                    Caption { Layout.fillWidth: true; elide: Text.ElideRight; pal: s.pal; size: 0.6 * s.u; text: [s.sys.osName, s.sys.plasmaVersion ? "Plasma " + s.sys.plasmaVersion : "", s.sys.kernel ? "kernel " + s.sys.kernel : ""].filter(x => x).join(" · ") }
                }
                // the weather, from the tray weather widget's station: now, then the next three days
                Rectangle { visible: s.hasWeather; Layout.preferredWidth: 1; Layout.preferredHeight: 2.4 * s.u; color: s.pal.track }
                RowLayout {
                    id: weatherRow
                    objectName: "weather"
                    WeatherClick { style: s }
                    visible: s.hasWeather
                    Layout.minimumWidth: implicitWidth
                    spacing: 0.8 * s.u
                    Kirigami.Icon { source: s.wx.icon; Layout.preferredWidth: 2.4 * s.u; Layout.preferredHeight: 2.4 * s.u }
                    Row {
                        Text { id: wxTemp; text: Fmt.num(s.wx.temp); color: s.pal.text; font.family: s.uiFont; font.pixelSize: 2.4 * s.u; font.weight: Font.ExtraLight }
                        Text { text: "°F"; color: s.pal.subtext; font.family: s.uiFont; font.pixelSize: 0.9 * s.u; anchors.baseline: wxTemp.baseline }
                    }
                    Column {
                        Text { text: s.wx.condition; width: Math.min(implicitWidth, 15 * s.u); elide: Text.ElideRight; color: s.pal.text; font.family: s.uiFont; font.pixelSize: 1 * s.u; font.weight: Font.Medium; font.capitalization: Font.Capitalize }
                        // the wind, then the town (Alan read "H/L" as lat/long); capped so a long town name
                        // trails off instead of pushing the header's status off the edge
                        Caption { pal: s.pal; size: 0.6 * s.u; width: Math.min(implicitWidth, 15 * s.u); elide: Text.ElideRight; text: [s.wx.wind, s.wx.place].filter(x => x).join(" · ") }
                    }
                    Repeater {
                        model: s.wx.days
                        delegate: Column {
                            required property var modelData
                            Layout.leftMargin: 0.6 * s.u
                            spacing: 0.1 * s.u
                            Caption { anchors.horizontalCenter: parent.horizontalCenter; pal: s.pal; size: 0.55 * s.u; text: modelData.day }
                            Kirigami.Icon { anchors.horizontalCenter: parent.horizontalCenter; source: modelData.icon; width: 1.3 * s.u; height: width }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Fmt.num(modelData.high) + "°"; color: s.pal.subtext; font.family: s.mono; font.pixelSize: 0.62 * s.u }
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Pair { Layout.minimumWidth: implicitWidth; label: "up"; value: Fmt.duration(s.sys.uptime) }
                Pair { Layout.minimumWidth: implicitWidth; label: "load"; value: [s.sys.loadAverage, s.sys.loadAverage5, s.sys.loadAverage15].map(v => Fmt.num(v, 2)).join(" ") }
                // procs and threads made room for the weather
                Text {
                    readonly property var status: Temps.status(s.sys.temps)
                    text: status.text
                    Layout.minimumWidth: implicitWidth
                    color: ({ normal: s.pal.accent, warm: s.pal.warn, hot: s.pal.hot })[status.level] || s.pal.subtext
                    font.family: s.mono; font.pixelSize: 0.72 * s.u
                }
            }
        }

        // CPU (two rows tall)
        Tile {
            Layout.rowSpan: 2
            Layout.preferredWidth: 1.1
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.6 * s.u
                Head { title: "CPU"; detail: Fmt.num(s.sys.cpuFreqGHz, 1) + " GHz" }
                RowLayout {
                    spacing: 1 * s.u
                    Ring { Layout.preferredWidth: 7 * s.u; Layout.preferredHeight: 7 * s.u; value: s.sys.cpuUsage; color: s.pal.accent; track: s.pal.track; big: Fmt.pct(s.sys.cpuUsage); small: "load"; textColor: s.pal.text; subColor: s.pal.subtext; fontFamily: s.uiFont }
                    Big { value: Fmt.num(s.sys.cpuTemp); unit: "°C"; sub: "Tctl" + s.sys.temps.filter(t => t.name.startsWith("CPU die")).map(t => " · die " + Fmt.temp(t.value)).join(""); valueColor: Fmt.tempColor(s.sys.cpuTemp, s.pal.text, s.pal.warn, s.pal.hot) }
                }
                Caption { pal: s.pal; size: 0.6 * s.u; text: s.sys.cpuCount + " threads"; Layout.topMargin: 0.6 * s.u }
                CoreBars { Layout.fillWidth: true; Layout.preferredHeight: 3 * s.u; values: s.sys.cores; color: s.pal.accent; warn: s.pal.warn; track: s.pal.track }
                Trend { title: "load · last 90 s"; values: s.sys.cpuHistory; color: s.pal.accent }
            }
        }

        // GPU (two rows tall). While a game is drawing, its frame rate joins the top row and
        // the trend (or, with no game, a local AI model's speed): the ring narrows to make room.
        Tile {
            Layout.rowSpan: 2
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.6 * s.u
                Head { title: "GPU"; detail: Fmt.num(s.sys.gpuClockGHz, 1) + " GHz" }
                RowLayout {
                    spacing: (!!s.spot ? 0.8 : 1) * s.u
                    Ring { Layout.preferredWidth: (!!s.spot ? 5.5 : 7) * s.u; Layout.preferredHeight: Layout.preferredWidth; value: s.sys.gpuUsage; color: s.pal.gpu; track: s.pal.track; big: Fmt.pct(s.sys.gpuUsage); small: "load"; textColor: s.pal.text; subColor: s.pal.subtext; fontFamily: s.uiFont }
                    Big { value: Fmt.num(s.sys.gpuTemp); unit: "°C"; sub: (!!s.spot ? "jct " : "edge · jct ") + Fmt.temp(s.sys.gpuJunction); valueColor: Fmt.tempColor(s.sys.gpuTemp, s.pal.text, s.pal.warn, s.pal.hot) }
                    Rectangle { visible: !!s.spot; Layout.preferredWidth: 1; Layout.preferredHeight: 4 * s.u; Layout.leftMargin: 0.2 * s.u; Layout.rightMargin: 0.2 * s.u; color: s.pal.track }
                    Big { visible: !!s.spot; value: s.spot ? s.spot.value : ""; unit: s.spot ? s.spot.unit : ""; sub: s.spot ? s.spot.sub : ""; valueColor: s.pal.accent }
                }
                // the game or model, then a model's quantization and context (one line can't hold them all)
                ColumnLayout {
                    visible: !!s.spot
                    Layout.fillWidth: true
                    spacing: 0.2 * s.u
                    Caption { Layout.fillWidth: true; pal: s.pal; size: 0.6 * s.u; color: s.pal.text; elide: Text.ElideRight; text: s.spot ? s.spot.title : "" }
                    Caption { visible: text !== ""; Layout.fillWidth: true; pal: s.pal; size: 0.6 * s.u; elide: Text.ElideRight; text: s.spot ? [s.spot.quant, s.spot.ctx].filter(x => x).join(" · ") : "" }
                }
                GridLayout {
                    columns: 2; Layout.fillWidth: true; Layout.topMargin: 0.6 * s.u
                    rowSpacing: 0.4 * s.u
                    Pair { Layout.fillWidth: true; label: "power"; value: Fmt.num(s.sys.gpuPower) + " / " + Fmt.num(s.sys.gpuPowerCap) + " W" }
                    Pair { Layout.fillWidth: true; label: "fan"; value: Fmt.fan(s.sys.gpuFan, s.sys.gpuFanPercent) }
                    Pair { Layout.fillWidth: true; label: "VRAM"; value: Fmt.bytes(s.sys.vramUsed) + " / " + Fmt.bytes(s.sys.vramTotal) }
                    Pair { Layout.fillWidth: true; label: "mem"; value: Fmt.temp(s.sys.gpuMemTemp) + " · " + Fmt.num(s.sys.gpuMemClockGHz, 2) + " GHz" }
                }
                Trend { visible: !!!s.spot; title: "load · last 90 s"; values: s.sys.gpuHistory; color: s.pal.gpu }
                // while gaming (or a model runs): load and frame rate (or speed) on one graph, each on its own scale
                ColumnLayout {
                    visible: !!s.spot
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.topMargin: 0.6 * s.u
                    spacing: 0.3 * s.u
                    RowLayout {
                        Layout.fillWidth: true
                        Caption { pal: s.pal; size: 0.55 * s.u; text: "● load"; color: s.pal.gpu }
                        Caption { pal: s.pal; size: 0.55 * s.u; text: "● " + (s.spot ? s.spot.unit : ""); color: s.pal.accent; Layout.leftMargin: 0.6 * s.u }
                        Item { Layout.fillWidth: true }
                        Value { pal: s.pal; family: s.mono; size: 0.62 * s.u; color: s.pal.subtext; text: s.spot ? s.spot.note : "" }
                    }
                    Item {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        HistoryGraph { anchors.fill: parent; values: s.sys.gpuHistory; color: s.pal.gpu; gridLines: 3; gridColor: s.pal.track; dot: false }
                        HistoryGraph { anchors.fill: parent; values: s.spot ? s.spot.history : []; maxValue: 0; filled: false; color: s.pal.accent; lineWidth: 2 }
                    }
                }
            }
        }

        // memory
        Tile {
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.4 * s.u
                Head { title: "Memory"; detail: Fmt.bytes(s.sys.memUsed) + " / " + Fmt.bytes(s.sys.memTotal) }
                Big { value: Fmt.num(s.sys.memPercent); unit: "%"; sub: "in use" }
                Flow {
                    Layout.fillWidth: true
                    spacing: 1.2 * s.u
                    Pair { label: "free"; value: Fmt.bytes(s.sys.memAvailable) }
                    Pair { label: "cached"; value: Fmt.bytes(s.sys.memCached) }
                    Pair { label: "swap"; value: Fmt.bytes(s.sys.swapUsed) + " / " + Fmt.bytes(s.sys.swapTotal) }
                }
                HistoryGraph { Layout.fillWidth: true; Layout.fillHeight: true; values: s.sys.memHistory; color: s.pal.ram; gridLines: 1; gridColor: s.pal.track }
            }
        }

        // network
        Tile {
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.4 * s.u
                // what the graph's tallest point is worth, as it rescales to the traffic
                Head {
                    readonly property real peak: Fmt.netPeak(s.sys.downHistory, s.sys.upHistory)
                    title: "Network"; detail: isFinite(peak) ? "<font color='" + s.pal.subtext + "'>peak " + Fmt.rate(peak) + "</font>" : ""
                }
                Row {
                    spacing: 1.6 * s.u
                    Big { value: Fmt.rateParts(s.sys.netDown).value; unit: " " + Fmt.rateParts(s.sys.netDown).unit; sub: "↓ down"; subColor: s.pal.accent; valueColor: Fmt.busy(s.sys.netDown, Fmt.BUSY_NET) ? s.pal.text : s.pal.subtext }
                    Big { value: Fmt.rateParts(s.sys.netUp).value; unit: " " + Fmt.rateParts(s.sys.netUp).unit; sub: "↑ up"; subColor: s.pal.warn; valueColor: Fmt.busy(s.sys.netUp, Fmt.BUSY_NET) ? s.pal.text : s.pal.subtext }
                }
                Repeater {
                    model: s.sys.addresses
                    delegate: Pair { required property var modelData; label: modelData.name; value: modelData.address }
                }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    readonly property real peak: Fmt.netScale(s.sys.downHistory, s.sys.upHistory)
                    HistoryGraph { anchors.fill: parent; values: s.sys.downHistory; maxValue: parent.peak; color: s.pal.accent; gridLines: 1; gridColor: s.pal.track }
                    HistoryGraph { anchors.fill: parent; values: s.sys.upHistory; maxValue: parent.peak; color: s.pal.warn; filled: false }
                }
            }
        }

        // storage
        Tile {
            id: storageTile
            // each drive's own read and write, while every row still fits with that extra line
            readonly property bool showIo: height >= (3.4 + 3.4 * s.sys.disks.length) * s.u
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.7 * s.u
                Head { title: "Storage"; detail: Fmt.readWrite(s.sys.diskRead, s.sys.diskWrite, s.pal.text, s.pal.subtext) }
                Repeater {
                    model: s.sys.disks
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0.25 * s.u
                        readonly property var temp: s.sys.diskTemp(modelData.disk)
                        RowLayout {
                            spacing: 0.8 * s.u
                            Value { pal: s.pal; family: s.mono; size: 0.72 * s.u; text: modelData.name }
                            Value {
                                visible: !!parent.parent.temp
                                pal: s.pal; family: s.mono; size: 0.72 * s.u
                                text: parent.parent.temp ? Fmt.temp(parent.parent.temp.value) : ""
                                color: parent.parent.temp ? Fmt.tempColor(parent.parent.temp.value, s.pal.subtext, s.pal.warn, s.pal.hot, parent.parent.temp.warn, parent.parent.temp.hot) : s.pal.subtext
                            }
                            Item { Layout.fillWidth: true }
                            Value { pal: s.pal; family: s.mono; size: 0.72 * s.u; color: s.pal.subtext; text: Fmt.bytes(modelData.used) + " / " + Fmt.bytes(modelData.total) }
                        }
                        Meter { Layout.fillWidth: true; Layout.preferredHeight: 0.35 * s.u; value: modelData.percent; color: Fmt.fillColor(modelData.percent, s.pal.accent, s.pal.warn); track: s.pal.track }
                        Value {
                            objectName: "diskIo"
                            readonly property var io: s.sys.diskIo(modelData.disk)
                            visible: storageTile.showIo && !!io
                            Layout.alignment: Qt.AlignRight
                            pal: s.pal; family: s.mono; size: 0.62 * s.u; color: s.pal.subtext
                            text: io ? Fmt.readWrite(io.read, io.write, s.pal.text, s.pal.subtext) : ""
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        // top processes
        Tile {
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.4 * s.u
                Head { title: "Top processes"; detail: "cpu · mem" }
                ProcessList { Layout.fillWidth: true; Layout.fillHeight: true; clip: true; rows: s.sys.processes; pal: s.pal; mono: s.mono; fontSize: 0.72 * s.u }
            }
        }

        // temperatures: one cell per part, the motherboard's sensors as bars, then history
        Tile {
            Layout.columnSpan: 4
            Layout.fillHeight: false
            Layout.preferredHeight: 9 * s.u
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.6 * s.u
                Head { title: "Temperatures · °C"; detail: s.sys.temps.length ? s.sys.temps.length + " sensors" : "" }
                RowLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    spacing: 1.2 * s.u
                    Repeater { model: s.sys.partTemps; delegate: TempCell {} }
                    // motherboard: the BIOS doesn't name these, so they're numbered
                    ColumnLayout {
                        visible: s.sys.boardTemps.length > 0
                        Layout.alignment: Qt.AlignTop
                        Layout.fillHeight: true
                        spacing: 0.25 * s.u
                        Caption { pal: s.pal; size: 0.55 * s.u; text: "Board" }
                        Row {
                            Layout.fillHeight: true
                            spacing: 0.5 * s.u
                            Repeater {
                                model: s.sys.boardTemps
                                delegate: Column {
                                    required property var modelData
                                    readonly property color heat: Fmt.tempColor(modelData.value, s.pal.accent, s.pal.warn, s.pal.hot, modelData.warn, modelData.hot)
                                    height: parent.height
                                    spacing: 0.15 * s.u
                                    Rectangle {
                                        id: bar
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 0.45 * s.u; height: parent.height - num.height - parent.spacing
                                        radius: width / 2; color: s.pal.track
                                        Rectangle {
                                            anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius
                                            height: parent.height * Math.max(0.05, Math.min(1, (modelData.value - 20) / (modelData.hot + 10 - 20)))
                                            color: parent.parent.heat
                                        }
                                    }
                                    Text {
                                        id: num
                                        text: Fmt.num(modelData.value); color: s.pal.subtext
                                        font.family: s.mono; font.pixelSize: 0.62 * s.u
                                    }
                                }
                            }
                        }
                    }
                    // history, 20 °C to 100 °C, last 90 s
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        Layout.minimumWidth: 12 * s.u; Layout.preferredWidth: 12 * s.u
                        Layout.leftMargin: 0.8 * s.u
                        spacing: 0.25 * s.u
                        Row {
                            Layout.fillWidth: true; clip: true
                            spacing: 1 * s.u
                            Repeater {
                                model: [["CPU", s.pal.accent], ["GPU jct", s.pal.gpu], ["NVMe", s.pal.ram]]
                                delegate: Caption { required property var modelData; pal: s.pal; size: 0.55 * s.u; text: "● " + modelData[0]; color: modelData[1] }
                            }
                        }
                        Item {
                            Layout.fillWidth: true; Layout.fillHeight: true
                            function shift(list) { return list.map(v => v > 0 ? v - 20 : 0); }
                            HistoryGraph { anchors.fill: parent; maxValue: 80; filled: false; color: s.pal.ram; values: parent.shift(s.sys.ssdTempHistory); gridLines: 1; gridColor: s.pal.track }
                            HistoryGraph { anchors.fill: parent; maxValue: 80; filled: false; color: s.pal.gpu; values: parent.shift(s.sys.gpuTempHistory) }
                            HistoryGraph { anchors.fill: parent; maxValue: 80; filled: false; color: s.pal.accent; values: parent.shift(s.sys.cpuTempHistory) }
                        }
                    }
                }
            }
        }
    }
}
