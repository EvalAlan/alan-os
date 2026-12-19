#!/bin/bash
# Alan-OS settings a Global Theme can't carry: effects, fonts, search, shortcuts.
# Safe to re-run. Changes only the keys listed here.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
w() { cfg "$1" "$2" "$3" "$4"; }
sc() { cfg kglobalshortcutsrc "services/$1" "$2" "$3"; }

# Frosted glass, rounded corners, macOS-style effects
w kwinrc Plugins blurEnabled true
w kwinrc Effect-blur BlurStrength 12
w kwinrc Effect-blur NoiseStrength 3
w kwinrc Plugins kwin4_effect_shapecornersEnabled true   # needs kwin-effect-rounded-corners
w kwinrc Plugins magiclampEnabled true                  # genie minimise
w kwinrc Plugins squashEnabled false
# Snappier animations, and apps open out of the dock (effects/alanos_dockzoom replaces "Scale")
w kdeglobals KDE AnimationDurationFactor 0.75
w kwinrc Plugins scaleEnabled false
w kwinrc Plugins alanos_dockzoomEnabled true
w kwinrc Plugins fallapartEnabled false   # windows close with the same zoom-and-fade as they open
w kwinrc Plugins shakecursorEnabled true
w kwinrc Effect-overview BorderActivate 7               # top-left hot corner = overview
w kwinrc Windows Placement Centered
w kwinrc TabBox LayoutName big_icons

# Spotlight-style search
w krunnerrc General FreeFloating true
# Tapping Meta opens search (the Alan-OS menu replaces the Kickoff launcher)
w kwinrc ModifierOnlyShortcuts Meta "org.kde.krunner,/App,,toggleDisplay"

# Bigger Spotlight-style search (KRunner scaled 1.25x)
mkdir -p "$ALANOS_CONFIG/systemd/user/plasma-krunner.service.d"
cp "$(dirname "$0")/krunner/alanos-size.conf" "$ALANOS_CONFIG/systemd/user/plasma-krunner.service.d/"
systemctl --user daemon-reload

# Inter as the UI font (fonts/ is installed by install.sh)
if command -v fc-list >/dev/null && grep -qi '^Inter' <<<"$(fc-list : family)"; then
  w kdeglobals General font "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General menuFont "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General toolBarFont "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals General smallestReadableFont "Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  w kdeglobals WM activeFont "Inter,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
fi

# GTK apps put their menus in the top bar
mkdir -p "$ALANOS_CONFIG/plasma-workspace/env"
printf '#!/bin/sh\n# Global menu for GTK apps in Plasma only\nexport GTK_MODULES="${GTK_MODULES:+$GTK_MODULES:}appmenu-gtk-module"\n' > "$ALANOS_CONFIG/plasma-workspace/env/appmenu-gtk.sh"

# macOS shortcuts (take effect at next login)
sc org.kde.krunner.desktop _launch "Meta+Space	Alt+Space	Alt+F2	Search"
sc org.kde.spectacle.desktop FullScreenScreenShot "Meta+Shift+3"
sc org.kde.spectacle.desktop RectangularRegionScreenShot "Meta+Shift+4"
sc org.kde.spectacle.desktop _launch "Meta+Shift+5	Print"
sc org.kde.spectacle.desktop ActiveWindowScreenShot "Meta+Print"

alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_workspace >/dev/null 2>&1 || true
alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_framerate >/dev/null 2>&1 || true
alanos_qdbus org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
echo "KWin and desktop settings applied."
