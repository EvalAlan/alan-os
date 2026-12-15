import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.batterymonitor

// Alan-OS "Stay Awake": a coffee cup in the tray, like Caffeine on macOS.
// Uses Plasma's own manual sleep block (the same switch as in the Power applet), so both stay in step.
PlasmoidItem {
    id: root

    InhibitionControl { id: control }

    readonly property bool manual: control.isManuallyInhibited
    readonly property var others: (control.requestedInhibitions || [])
    readonly property bool awake: manual || control.hasInhibition

    function toggle() {
        if (manual) control.uninhibit();
        else control.inhibit(i18n("Stay Awake is on"));
    }

    Plasmoid.icon: awake ? "caffeine-cup-full" : "caffeine-cup-empty"
    Plasmoid.status: PlasmaCore.Types.ActiveStatus
    toolTipMainText: manual ? "Staying awake" : (awake ? "Kept awake by an app" : "Sleep allowed")
    toolTipSubText: manual ? "Sleep and screen locking are paused. Click to allow them again."
                           : (awake ? "An app is blocking sleep right now. Click to keep the PC awake after it stops too."
                                    : "Click to keep the PC awake (no sleep, no screen lock).")

    preferredRepresentation: compactRepresentation
    compactRepresentation: MouseArea {
        hoverEnabled: true
        onClicked: root.toggle()
        Kirigami.Icon {
            anchors.fill: parent
            source: Plasmoid.icon
            fallback: root.awake ? "system-suspend-inhibited" : "system-suspend"
            active: parent.containsMouse
        }
    }
    fullRepresentation: Item {}

    // Keyboard shortcut (set in the widget's settings, Alan-OS uses Super+Ctrl+I) toggles too.
    Plasmoid.onActivated: root.toggle()
}
