import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Alan-OS menu: a one-colour distro logo (setup/logo.py picks it) that opens a compact system menu,
// like the Apple menu on macOS.
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.icon: "start-here-kde-plasma"
    toolTipMainText: "Alan-OS"
    toolTipSubText: ""

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source) => disconnectSource(source)
        function run(cmd) { connectSource(cmd) }
    }

    function act(cmd) { exec.run(cmd) }

    fullRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: height * 1.25
        Layout.preferredWidth: height * 1.25
        hoverEnabled: true
        onPressed: menu.openRelative()

        Rectangle {   // soft pill behind the logo while the menu is open or hovered
            anchors.centerIn: parent
            width: parent.width; height: parent.height * 0.82
            radius: 5
            color: Kirigami.Theme.textColor
            opacity: button.pressed ? 0.18 : (button.containsMouse ? 0.10 : 0)
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        // The logo in one colour (like the Apple logo): light on dark bars, dark on light bars.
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
                onClicked: root.act("sh -c 'command -v cachyos-pi >/dev/null && exec cachyos-pi; command -v plasma-discover >/dev/null && exec plasma-discover; exec systemsettings'") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "Force Quit…  (click a window)"; icon: "process-stop"
                onClicked: root.act("qdbus6 org.kde.KWin /KWin org.kde.KWin.killWindow") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "Sleep"; icon: "system-suspend"
                onClicked: root.act("systemctl suspend") }
            PlasmaExtras.MenuItem { text: "Restart…"; icon: "system-reboot"
                onClicked: root.act("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptReboot") }
            PlasmaExtras.MenuItem { text: "Shut Down…"; icon: "system-shutdown"
                onClicked: root.act("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptShutDown") }
            PlasmaExtras.MenuItem { separator: true }
            PlasmaExtras.MenuItem { text: "Lock Screen"; icon: "system-lock-screen"
                onClicked: root.act("loginctl lock-session") }
            PlasmaExtras.MenuItem { text: "Log Out…"; icon: "system-log-out"
                onClicked: root.act("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptLogout") }
        }
    }
}
