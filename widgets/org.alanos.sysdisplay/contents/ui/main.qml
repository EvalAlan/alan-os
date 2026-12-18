import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import QtQuick.Layouts

// Alan-OS System Display: a live readout of the computer that fills one screen.
// The style (Glass column, Instrument panel, Floating type) is chosen in Configure.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var styleFiles: ({ column: "GlassColumn.qml", panel: "InstrumentPanel.qml", floating: "FloatingType.qml" })
    readonly property string styleFile: styleFiles[Plasmoid.configuration.style] || styleFiles.column

    // The desktop's wallpaper item, for the frosted glass. It appears a moment after startup,
    // so look for it until it's there (see docs/superpowers/notes/2026-12-18-sysdisplay-blur.md).
    property Item wallpaper: null
    function findWallpaper() {
        for (let p = root.parent; p; p = p.parent) {
            if (p.wallpaper !== undefined && p.wallpaper) { wallpaper = p.wallpaper; return; }
        }
    }
    Timer { interval: 1000; repeat: true; running: root.wallpaper === null; triggeredOnStart: true; onTriggered: root.findWallpaper() }

    Palette {
        id: pal
        light: Kirigami.Theme.backgroundColor.hslLightness > 0.5
    }
    SystemData { id: systemData }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumHeight: Kirigami.Units.gridUnit * 12
        Layout.preferredWidth: Kirigami.Units.gridUnit * 60
        Layout.preferredHeight: Kirigami.Units.gridUnit * 34
        Loader {
            id: style
            anchors.fill: parent
            source: root.styleFile
            onLoaded: {
                item.sys = systemData;
                item.pal = pal;
                item.wallpaper = Qt.binding(() => root.wallpaper);
            }
        }
    }
}
