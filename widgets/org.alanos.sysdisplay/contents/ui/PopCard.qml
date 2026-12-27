import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

// The frame of a card that opens over a style: tabs, a small note and × along the top, and
// whatever the card puts inside below. A click on the card itself stays on it.
// bare (the floating styles): thin light type on a soft dark haze, like the rest of those styles.
Glass {
    id: card
    property var sys
    property real u: 19.2
    property string uiFont
    property string mono
    property bool open: false
    property int tab: 0
    property var tabs: []               // [{ id, text }]
    property string note: ""
    default property alias body: bodyColumn.data
    signal closed()
    signal tabClicked(int index)

    // Floating type's text stays light in both light and dark mode
    readonly property color ink: bare ? "#f1f5f9" : pal.text
    readonly property color inkSoft: bare ? "#e2e8f0" : pal.subtext
    readonly property color track: bare ? "#33e2e8f0" : pal.track

    visible: open
    width: 40 * u
    height: 23 * u
    radius: 1.25 * u
    onOpenChanged: if (open) refresh()

    component Tab: Rectangle {
        required property int index
        required property var modelData
        objectName: modelData.id + "Tab"
        readonly property bool current: card.tab === index
        implicitWidth: label.implicitWidth + 1.8 * card.u
        implicitHeight: 1.7 * card.u
        radius: height / 2
        color: card.bare ? "transparent" : current ? card.pal.accent : tabMouse.containsMouse ? card.track : "transparent"
        Text {
            id: label
            text: modelData.text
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
        MouseArea { id: tabMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { card.tab = parent.index; card.tabClicked(parent.index); } }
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
            Repeater { model: card.tabs; delegate: Tab {} }
            Caption {
                Layout.fillWidth: true; Layout.leftMargin: card.u
                horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
                pal: card.pal; color: card.inkSoft; size: 0.6 * card.u
                text: card.note
            }
            Text {
                objectName: "closeCard"
                text: "×"; color: closeMouse.containsMouse ? card.ink : card.inkSoft
                font.family: card.uiFont; font.pixelSize: 1.5 * card.u; leftPadding: 0.5 * card.u
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: card.closed() }
            }
        }

        ColumnLayout {
            id: bodyColumn
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 0.8 * card.u
        }
    }
}
