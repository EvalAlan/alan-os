import QtQuick
import QtQuick.Layouts
import "Fmt.js" as Fmt

// Style 2: the whole screen becomes a dashboard of glass tiles, with the most detail.
StyleBase {
    id: s
    readonly property real gap: 1 * u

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
        Row {
            Text { text: parent.parent.value; color: parent.parent.valueColor; font.family: s.uiFont; font.pixelSize: 2.8 * s.u; font.weight: Font.ExtraLight }
            Text { text: parent.parent.unit; color: s.pal.subtext; font.family: s.uiFont; font.pixelSize: 1.1 * s.u; anchors.baseline: parent.children[0].baseline }
        }
        Caption { pal: s.pal; size: 0.6 * s.u; text: parent.sub; topPadding: 0.3 * s.u }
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

    GridLayout {
        anchors { fill: parent; topMargin: 3 * s.u; leftMargin: 2 * s.u; rightMargin: 2 * s.u; bottomMargin: 6.2 * s.u }
        columns: 4
        rowSpacing: s.gap
        columnSpacing: s.gap

        // header strip
        Tile {
            Layout.columnSpan: 4
            Layout.fillHeight: false
            Layout.preferredHeight: 4.2 * s.u
            RowLayout {
                anchors { fill: parent; leftMargin: 1.4 * s.u; rightMargin: 1.4 * s.u }
                spacing: 2 * s.u
                Text { text: s.time; color: s.pal.text; font.family: s.uiFont; font.pixelSize: 2.4 * s.u; font.weight: Font.ExtraLight }
                Column {
                    Text { text: s.sys.hostname; color: s.pal.text; font.family: s.uiFont; font.pixelSize: 1 * s.u; font.weight: Font.Medium; font.capitalization: Font.Capitalize }
                    Caption { pal: s.pal; size: 0.6 * s.u; text: [s.sys.osName, s.sys.plasmaVersion ? "Plasma " + s.sys.plasmaVersion : "", s.sys.kernel ? "kernel " + s.sys.kernel : ""].filter(x => x).join(" · ") }
                }
                Item { Layout.fillWidth: true }
                Pair { label: "up"; value: Fmt.duration(s.sys.uptime) }
                Pair { label: "load"; value: Fmt.num(s.sys.loadAverage, 2) }
                Text {
                    readonly property real hottest: Math.max(s.sys.cpuTemp || 0, s.sys.gpuJunction || 0)
                    text: hottest >= 90 ? "● running hot" : hottest >= 75 ? "● warm" : "● all temps normal"
                    color: Fmt.tempColor(hottest, s.pal.accent, s.pal.warn, s.pal.hot)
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
                    Big { value: Fmt.num(s.sys.cpuTemp); unit: "°C"; sub: "Tctl"; valueColor: Fmt.tempColor(s.sys.cpuTemp, s.pal.text, s.pal.warn, s.pal.hot) }
                }
                Caption { pal: s.pal; size: 0.6 * s.u; text: s.sys.cpuCount + " threads"; Layout.topMargin: 0.6 * s.u }
                CoreBars { Layout.fillWidth: true; Layout.preferredHeight: 3 * s.u; values: s.sys.cores; color: s.pal.accent; warn: s.pal.warn; track: s.pal.track }
                HistoryGraph { Layout.fillWidth: true; Layout.fillHeight: true; Layout.topMargin: 0.6 * s.u; values: s.sys.cpuHistory; color: s.pal.accent }
            }
        }

        // GPU (two rows tall)
        Tile {
            Layout.rowSpan: 2
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.6 * s.u
                Head { title: "GPU"; detail: Fmt.num(s.sys.gpuClockGHz, 1) + " GHz" }
                RowLayout {
                    spacing: 1 * s.u
                    Ring { Layout.preferredWidth: 7 * s.u; Layout.preferredHeight: 7 * s.u; value: s.sys.gpuUsage; color: s.pal.gpu; track: s.pal.track; big: Fmt.pct(s.sys.gpuUsage); small: "load"; textColor: s.pal.text; subColor: s.pal.subtext; fontFamily: s.uiFont }
                    Big { value: Fmt.num(s.sys.gpuTemp); unit: "°C"; sub: "edge · jct " + Fmt.temp(s.sys.gpuJunction); valueColor: Fmt.tempColor(s.sys.gpuTemp, s.pal.text, s.pal.warn, s.pal.hot) }
                }
                GridLayout {
                    columns: 2; Layout.fillWidth: true; Layout.topMargin: 0.6 * s.u
                    rowSpacing: 0.4 * s.u
                    Pair { Layout.fillWidth: true; label: "power"; value: Fmt.num(s.sys.gpuPower) + " W" }
                    Pair { Layout.fillWidth: true; label: "fan"; value: Fmt.num(s.sys.gpuFan) + " rpm" }
                    Pair { Layout.fillWidth: true; label: "VRAM"; value: Fmt.bytes(s.sys.vramUsed) + " / " + Fmt.bytes(s.sys.vramTotal) }
                    Pair { Layout.fillWidth: true; label: "mem"; value: Fmt.temp(s.sys.gpuMemTemp) }
                }
                HistoryGraph { Layout.fillWidth: true; Layout.fillHeight: true; Layout.topMargin: 0.6 * s.u; values: s.sys.gpuHistory; color: s.pal.gpu }
            }
        }

        // memory
        Tile {
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.4 * s.u
                Head { title: "Memory"; detail: Fmt.bytes(s.sys.memUsed) + " / " + Fmt.bytes(s.sys.memTotal) }
                Big { value: Fmt.num(s.sys.memPercent); unit: "%"; sub: "in use · swap " + Fmt.bytes(s.sys.swapUsed) }
                HistoryGraph { Layout.fillWidth: true; Layout.fillHeight: true; values: s.sys.memHistory; color: s.pal.ram }
            }
        }

        // network
        Tile {
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.4 * s.u
                Head { title: "Network" }
                Row {
                    spacing: 1.6 * s.u
                    Big { value: Fmt.rate(s.sys.netDown).split(" ")[0]; unit: " " + Fmt.rate(s.sys.netDown).split(" ")[1]; sub: "↓ down" }
                    Big { value: Fmt.rate(s.sys.netUp).split(" ")[0]; unit: " " + Fmt.rate(s.sys.netUp).split(" ")[1]; sub: "↑ up" }
                }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    readonly property real peak: Math.max(1, Math.max.apply(null, s.sys.downHistory.concat(s.sys.upHistory)) * 1.15)
                    HistoryGraph { anchors.fill: parent; values: s.sys.downHistory; maxValue: parent.peak; color: s.pal.accent }
                    HistoryGraph { anchors.fill: parent; values: s.sys.upHistory; maxValue: parent.peak; color: s.pal.warn; filled: false }
                }
            }
        }

        // storage
        Tile {
            ColumnLayout {
                anchors { fill: parent; margins: 1.1 * s.u }
                spacing: 0.7 * s.u
                Head { title: "Storage"; detail: "r " + Fmt.rate(s.sys.diskRead) + " · w " + Fmt.rate(s.sys.diskWrite) }
                Repeater {
                    model: s.sys.disks
                    delegate: ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 0.25 * s.u
                        RowLayout {
                            Value { pal: s.pal; family: s.mono; size: 0.72 * s.u; text: modelData.name }
                            Item { Layout.fillWidth: true }
                            Value { pal: s.pal; family: s.mono; size: 0.72 * s.u; color: s.pal.subtext; text: Fmt.bytes(modelData.used) + " / " + Fmt.bytes(modelData.total) }
                        }
                        Meter { Layout.fillWidth: true; Layout.preferredHeight: 0.35 * s.u; value: modelData.percent; color: Fmt.fillColor(modelData.percent, s.pal.accent, s.pal.warn); track: s.pal.track }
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
    }
}
