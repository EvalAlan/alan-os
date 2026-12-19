import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "Fmt.js" as Fmt

// Style 3: no panels. Thin type and glowing graphs straight on the wallpaper, with a soft
// shadow so it reads on any image. Text stays light in both light and dark mode.
StyleBase {
    id: s
    readonly property color ink: "#f1f5f9"
    readonly property color inkSoft: "#e2e8f0"

    component Line: ColumnLayout {
        id: line
        property string label
        property string value
        property string sub
        property var history: []
        property real peak: 100
        property color color: s.pal.accent
        property color valueColor: s.ink
        property bool filled: true
        Layout.fillWidth: true
        Layout.bottomMargin: 1.6 * s.u
        spacing: 0.5 * s.u
        RowLayout {
            spacing: 1 * s.u
            Caption { size: 0.6 * s.u; color: s.inkSoft; text: line.label; Layout.preferredWidth: 4.5 * s.u }
            Text { text: line.value; color: line.valueColor; font.family: s.uiFont; font.pixelSize: 2.4 * s.u; font.weight: Font.ExtraLight }
            Text { text: line.sub; color: s.inkSoft; font.family: s.mono; font.pixelSize: 0.75 * s.u; Layout.alignment: Qt.AlignBaseline }
        }
        HistoryGraph { Layout.fillWidth: true; Layout.preferredHeight: 1.7 * s.u; values: line.history; maxValue: line.peak; color: line.color; lineWidth: 1.3; filled: line.filled }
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
            Caption {
                Layout.alignment: Qt.AlignRight
                Layout.bottomMargin: 2.2 * s.u
                size: 0.6 * s.u; color: s.inkSoft; font.letterSpacing: 0.35 * 0.6 * s.u * 2
                text: [Qt.formatDate(new Date(), "dddd"), s.sys.hostname, "up " + Fmt.duration(s.sys.uptime)].filter(x => x).join(" · ")
            }
            // while a full-screen window (a game) is drawing: its frame rate
            Line {
                visible: s.sys.gaming
                label: "FPS"; value: Fmt.num(s.sys.gameFps)
                sub: s.sys.gameName + " · " + Fmt.num(s.sys.gameFrametime, 1) + " ms"
                history: s.sys.fpsHistory; peak: 0; filled: false; color: s.pal.accent
            }
            Line {
                label: "CPU"; value: Fmt.pct(s.sys.cpuUsage)
                sub: Fmt.num(s.sys.cpuFreqGHz, 1) + " GHz · " + Fmt.temp(s.sys.cpuTemp)
                history: s.sys.cpuHistory; color: s.pal.accent
            }
            Line {
                label: "GPU"; value: Fmt.pct(s.sys.gpuUsage)
                sub: Fmt.num(s.sys.gpuPower) + " W · " + Fmt.temp(s.sys.gpuTemp) + " · " + Fmt.bytes(s.sys.vramUsed)
                history: s.sys.gpuHistory; color: s.pal.gpu
            }
            Line {
                label: "RAM"; value: Fmt.bytes(s.sys.memUsed)
                sub: "of " + Fmt.bytes(s.sys.memTotal) + " · swap " + Fmt.bytes(s.sys.swapUsed)
                history: s.sys.memHistory; color: s.pal.ram
            }
            Line {
                id: net
                label: "NET"; value: Fmt.rateParts(s.sys.netDown).value
                sub: (Fmt.rateParts(s.sys.netDown).unit + " ↓ · ").replace(/^\s+/, "") + Fmt.rate(s.sys.netUp) + " ↑"
                history: s.sys.downHistory; peak: Math.max(1, Math.max.apply(null, s.sys.downHistory) * 1.15); color: s.pal.accent
            }
            Repeater {
                model: s.sys.disks
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.bottomMargin: 0.4 * s.u
                    Text { text: modelData.name; color: s.inkSoft; font.family: s.mono; font.pixelSize: 0.75 * s.u }
                    Item { Layout.fillWidth: true }
                    // a thin line of dashes: filled part bright, the rest faint
                    Text {
                        readonly property int cells: 14
                        readonly property int on: Math.round(cells * Math.max(0, Math.min(100, modelData.percent)) / 100)
                        textFormat: Text.StyledText
                        text: "━".repeat(on) + "<font color='#55e2e8f0'>" + "━".repeat(cells - on) + "</font>"
                        color: Fmt.fillColor(modelData.percent, s.inkSoft, s.pal.warn)
                        font.family: s.mono; font.pixelSize: 0.75 * s.u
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
