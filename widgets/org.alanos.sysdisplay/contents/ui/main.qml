import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasma5support as P5Support
import "Alerts.js" as Alerts

// Alan-OS System Display: a live readout of the computer that fills one screen.
// The style (Glass column, Instrument panel, Floating type, Floating panel) is chosen in Configure.
PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var styleFiles: ({ column: "GlassColumn.qml", panel: "InstrumentPanel.qml", floating: "FloatingType.qml",
                                         floatingpanel: "FloatingPanel.qml" })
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

    SysPalette {
        id: pal
        light: Kirigami.Theme.backgroundColor.hslLightness > 0.5
    }
    SystemData { id: systemData }
    // tell the user when a part stays too hot or a drive is nearly full
    property var alertState: ({})
    Timer {
        interval: 10000; repeat: true
        running: Plasmoid.configuration.alerts
        onTriggered: {
            const r = Alerts.step(root.alertState, systemData.temps, systemData.disks, Date.now() / 1000);
            root.alertState = r.state;
            r.alerts.forEach(a => notifier.connectSource(Alerts.command(a)));
        }
    }
    P5Support.DataSource { id: notifier; engine: "executable"; onNewData: source => disconnectSource(source) }
    // Plasma keeps a desktop widget's saved size; this display always fills its desktop
    FillDesktop { applet: root }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumHeight: Kirigami.Units.gridUnit * 12
        // made for a whole screen: Plasma places a new desktop widget at its preferred size
        Layout.preferredWidth: Screen.width > 0 ? Screen.width : Kirigami.Units.gridUnit * 60
        Layout.preferredHeight: Screen.height > 0 ? Screen.height : Kirigami.Units.gridUnit * 34
        Loader {
            id: style
            anchors.fill: parent
            // data and colours are set as the style is created, so nothing draws without them
            function load() { setSource(root.styleFile, { sys: systemData, pal: pal }); }
            Component.onCompleted: load()
            Connections { target: root; function onStyleFileChanged() { style.load(); } }
            onLoaded: {
                item.wallpaper = Qt.binding(() => root.wallpaper);
                item.dockSpace = Qt.binding(() => Plasmoid.configuration.dockSpace);
            }
        }
    }
}
