pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Alan-OS menu: a compact system menu with the selected logo.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.icon: "start-here-kde-plasma"
    toolTipMainText: "Alan-OS"
    toolTipSubText: ""

    readonly property string wallpaperStatusCommand: "sh -c '"
        + "if command -v wallpaper-span >/dev/null || [ -x \"$HOME/.local/bin/wallpaper-span\" ]; then "
        + "printf \"available \"; systemctl --user is-enabled wallpaper-span.timer 2>/dev/null || :; "
        + "fi'"
    readonly property string nextWallpaperCommand: "sh -c '"
        + "span=$(command -v wallpaper-span) || span=\"$HOME/.local/bin/wallpaper-span\"; "
        + "exec \"$span\" next'"
    readonly property string pauseRotationCommand: "systemctl --user disable --now wallpaper-span.timer"
    readonly property string resumeRotationCommand: "systemctl --user enable --now wallpaper-span.timer"
    // installed by the optional setup/omarchy-keys.sh
    readonly property string keysStatusCommand: "sh -c 'test -x \"$HOME/.local/bin/alanos-keys\"'"
    // installed by setup/modes.sh: "focus:on accent:off dock"
    readonly property string modesStatusCommand: "sh -c 'b=\"${XDG_DATA_HOME:-$HOME/.local/share}/alanos/bin\"; "
        + "[ -x \"$b/alanos-focus\" ] && echo \"focus:$(\"$b/alanos-focus\" status) accent:$(\"$b/alanos-accent\" status)$(\"$b/alanos-dock-edit\" available && echo \" dock\")\"'"
    property string modes: ""

    // the tray's stay awake switch; absent if this Plasma has no battery monitor module
    Loader { id: awake; source: "StayAwake.qml" }
    readonly property string stayAwakeRequest: Plasmoid.configuration.stayAwakeRequest || ""
    property string answered: ""
    onStayAwakeRequestChanged: {
        // not the one left over from the last session
        if (started.running || stayAwakeRequest === answered) return;
        answered = stayAwakeRequest;
        if (awake.item) awake.item.toggle();
    }
    Timer { id: started; interval: 1000; running: true }
    property bool keysAvailable: false
    property bool wallpaperAvailable: false
    property bool rotationAvailable: false
    property bool rotationEnabled: false

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source === root.wallpaperStatusCommand) {
                const result = (data.stdout || "").trim().split(/\s+/);
                root.wallpaperAvailable = result[0] === "available";
                root.rotationAvailable = ["enabled", "enabled-runtime", "disabled"].includes(result[1]);
                root.rotationEnabled = root.rotationAvailable && result[1] !== "disabled";
            } else if (source === root.keysStatusCommand) {
                root.keysAvailable = data["exit code"] === 0;
            } else if (source === root.modesStatusCommand) {
                root.modes = (data.stdout || "").trim();
            } else if (source === root.pauseRotationCommand || source === root.resumeRotationCommand) {
                Qt.callLater(root.refreshWallpaperStatus);
                if (data["exit code"] !== 0)
                    root.act("notify-send 'Alan-OS' 'Could not change wallpaper rotation.'");
            } else if (source === root.nextWallpaperCommand && data["exit code"] !== 0) {
                root.act("notify-send 'Alan-OS' 'Could not apply the next spanning wallpaper. Check that all displays are connected.'");
            }
        }
        function run(cmd) { connectSource(cmd) }
    }

    function act(cmd) { exec.run(cmd) }
    function dbus(args) {
        act("sh -c 'helper=\"${XDG_DATA_HOME:-$HOME/.local/share}/alanos/bin/qt-dbus\"; "
            + "if [ -x \"$helper\" ]; then exec \"$helper\" \"$@\"; fi; exec qdbus6 \"$@\"' alanos " + args)
    }
    function refreshWallpaperStatus() { act(wallpaperStatusCommand) }
    function refreshStatus() { refreshWallpaperStatus(); act(keysStatusCommand); act(modesStatusCommand) }
    function mode(command) { act("sh -c 'exec \"${XDG_DATA_HOME:-$HOME/.local/share}/alanos/bin/\"" + command + "'") }
    Component.onCompleted: refreshStatus()

    fullRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: height * 1.25
        Layout.preferredWidth: height * 1.25
        hoverEnabled: true
        onPressed: {
            root.refreshStatus();
            menu.openRelative();
        }

        Rectangle {   // soft pill behind the logo while the menu is open or hovered
            anchors.centerIn: parent
            width: parent.width; height: parent.height * 0.82
            radius: 5
            color: Kirigami.Theme.textColor
            opacity: button.pressed ? 0.18 : (button.containsMouse ? 0.10 : 0)
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        // Pick the logo variant with suitable contrast for the current bar.
        Image {
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.62); height: width
            readonly property color tc: Kirigami.Theme.textColor
            source: (0.299 * tc.r + 0.587 * tc.g + 0.114 * tc.b) > 0.5
                    ? "../images/logo-white.svg" : "../images/logo-dark.svg"
            sourceSize: Qt.size(width * 2, height * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
        }

        PlasmaExtras.Menu {
            id: menu
            visualParent: button
            placement: PlasmaExtras.Menu.BottomPosedLeftAlignedPopup

            PlasmaExtras.MenuItem { text: "About This PC"; icon: "help-about"
                onClicked: root.act("systemsettings kcm_about-distro") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "System Settings…"; icon: "systemsettings"
                onClicked: root.act("systemsettings") }
            PlasmaExtras.MenuItem { text: "Software…"; icon: "system-software-install"
                onClicked: root.act("sh -c 'exec \"${XDG_DATA_HOME:-$HOME/.local/share}/alanos/bin/alanos-software\"'") }
            PlasmaExtras.MenuItem {
                text: "Arrange Workspace"
                icon: "preferences-system-windows"
                onClicked: root.dbus("org.kde.KWin /component/kwin invokeShortcut 'Alan-OS Arrange Workspace'")
            }
            PlasmaExtras.MenuItem {
                text: root.modes.includes("focus:on") ? "End Focus Mode" : "Focus Mode"
                icon: "notifications-disabled"
                visible: root.modes !== ""
                onClicked: root.mode("alanos-focus")
            }
            PlasmaExtras.MenuItem {
                text: awake.item && awake.item.on ? "Allow Sleep" : "Stay Awake"
                icon: awake.item && awake.item.on ? "system-suspend" : "system-suspend-inhibited"
                visible: !!awake.item
                onClicked: awake.item.toggle()
            }
            PlasmaExtras.MenuItem {
                text: "Edit Dock…"
                icon: "document-edit"
                visible: root.modes.endsWith(" dock")
                onClicked: root.mode("alanos-dock-edit")
            }
            PlasmaExtras.MenuItem { text: "Keyboard Shortcuts"; icon: "preferences-desktop-keyboard-shortcut"
                visible: root.keysAvailable
                onClicked: root.act("sh -c 'exec \"$HOME/.local/bin/alanos-keys\"'") }
            PlasmaExtras.MenuItem { separator: true; visible: root.wallpaperAvailable }
            PlasmaExtras.MenuItem {
                text: "Next Wallpaper"
                icon: "preferences-desktop-wallpaper"
                visible: root.wallpaperAvailable
                onClicked: root.act(root.nextWallpaperCommand)
            }
            PlasmaExtras.MenuItem {
                text: root.rotationEnabled ? "Pause Wallpaper Rotation" : "Resume Wallpaper Rotation"
                icon: root.rotationEnabled ? "media-playback-pause" : "media-playback-start"
                visible: root.wallpaperAvailable && root.rotationAvailable
                onClicked: root.act(root.rotationEnabled ? root.pauseRotationCommand : root.resumeRotationCommand)
            }
            PlasmaExtras.MenuItem {
                text: root.modes.includes("accent:on") ? "Use the Teal Accent" : "Accent Color from Wallpaper"
                icon: "preferences-desktop-color"
                visible: root.modes !== ""
                onClicked: root.mode(root.modes.includes("accent:on") ? "alanos-accent off" : "alanos-accent on")
            }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "Force Quit a Window…"; icon: "process-stop"
                onClicked: root.dbus("org.kde.KWin /KWin org.kde.KWin.killWindow") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "Sleep"; icon: "system-suspend"
                onClicked: root.act("systemctl suspend") }
            PlasmaExtras.MenuItem { text: "Restart…"; icon: "system-reboot"
                onClicked: root.dbus("org.kde.LogoutPrompt /LogoutPrompt promptReboot") }
            PlasmaExtras.MenuItem { text: "Shut Down…"; icon: "system-shutdown"
                onClicked: root.dbus("org.kde.LogoutPrompt /LogoutPrompt promptShutDown") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "Lock Screen"; icon: "system-lock-screen"
                onClicked: root.act("loginctl lock-session") }
            PlasmaExtras.MenuItem { text: "Log Out…"; icon: "system-log-out"
                onClicked: root.dbus("org.kde.LogoutPrompt /LogoutPrompt promptLogout") }
        }
    }
}
