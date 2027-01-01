import QtQuick
import org.kde.plasma.private.batterymonitor

// The tray's own "block sleep and screen locking" switch. Plasma keeps one per session, shared by
// everything inside plasmashell, so the tray's Power popup always shows the same state.
Item {
    readonly property bool on: control.isManuallyInhibited
    function toggle() { on ? control.uninhibit() : control.inhibit("Stay awake (Alan-OS)"); }
    InhibitionControl { id: control }   // not silent: Plasma shows its own on-screen message
}
