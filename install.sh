#!/bin/bash
# Install and apply Alan-OS for the current user.
#   ./install.sh            build, install, apply colours/theme/settings (keeps your panels)
#   ./install.sh --layout   also rebuild the menu bars and dock from the theme layout
#   ./install.sh --light    use Alan-OS Light (default is the dark variant)
#   ./install.sh --check    check requirements without installing
#   ./install.sh --restore-panels  restore saved panels without uninstalling the theme
#   ./install.sh --uninstall  remove Alan-OS and put back what was there before
set -euo pipefail
cd "$(dirname "$0")"
source setup/lib.sh
LAYOUT=0; CHECK=0; LIGHT=0
for a in "$@"; do case "$a" in
  --layout) LAYOUT=1 ;; --check) CHECK=1 ;; --light) LIGHT=1 ;; --dark) LIGHT=0 ;;
  --restore-panels) exec ./setup/panels.sh --restore ;;
  --uninstall) exec ./setup/uninstall.sh ;;
  *) echo "unknown option: $a"; exit 2 ;; esac; done

required=()
for cmd in python3 gzip plasmashell kreadconfig6 kwriteconfig6 plasma-apply-colorscheme plasma-apply-desktoptheme systemctl; do
  command -v "$cmd" >/dev/null || required+=("$cmd")
done
alanos_qdbus --locate >/dev/null 2>&1 || required+=("Qt D-Bus client")
command -v magick >/dev/null || command -v convert >/dev/null || required+=("ImageMagick")
system_asset plasma/desktoptheme/default/widgets/panel-background.svgz >/dev/null || required+=("Breeze desktop theme")
for scheme in BreezeDark BreezeLight; do
  system_asset "color-schemes/$scheme.colors" >/dev/null || required+=("$scheme color scheme")
done
if ((${#required[@]})); then
  printf 'Missing required components:\n' >&2
  printf '  %s\n' "${required[@]}" >&2
  exit 1
fi
if ((CHECK)); then
  printf 'Required components found.\n'
  for cmd in rsvg-convert spectacle fc-list; do
    command -v "$cmd" >/dev/null || printf 'Optional utility missing: %s\n' "$cmd"
  done
  exit 0
fi

./build.sh
D=$ALANOS_DATA
mkdir -p "$D/plasma/desktoptheme" "$D/color-schemes" "$D/plasma/look-and-feel" "$D/plasma/plasmoids"
for t in build/plasma/desktoptheme/*/; do rm -rf "$D/plasma/desktoptheme/$(basename "$t")"; cp -r "$t" "$D/plasma/desktoptheme/"; done
cp build/color-schemes/*.colors "$D/color-schemes/"
mkdir -p "$D/icons"
for t in build/icons/*/; do [[ -d $t ]] || continue; rm -rf "$D/icons/$(basename "$t")"; cp -r "$t" "$D/icons/"; done
mkdir -p "$D/aurorae/themes"
for t in build/aurorae/*/; do rm -rf "$D/aurorae/themes/$(basename "$t")"; cp -r "$t" "$D/aurorae/themes/"; done
for l in lookandfeel/*/; do rm -rf "$D/plasma/look-and-feel/$(basename "$l")"; cp -r "$l" "$D/plasma/look-and-feel/"; done
for w in widgets/*/; do
  n=$(basename "$w"); rm -rf "$D/plasma/plasmoids/$n"; cp -r "$w" "$D/plasma/plasmoids/$n"
done
rm -rf "$D/plasma/plasmoids/org.alanos.awake"   # the Stay Awake cup was dropped: Power in the tray blocks sleep too
cp build/sysdisplay/SysPalette.qml "$D/plasma/plasmoids/org.alanos.sysdisplay/contents/ui/SysPalette.qml"
# the System Display's frame rate: KWin counts a full-screen window's frames and reports them to
# a small helper that D-Bus starts on the first report
cp -r scripts/alanos_framerate "$D/kwin/scripts/"
cfg kwinrc Plugins alanos_framerateEnabled true
mkdir -p "$D/dbus-1/services"
printf '[D-BUS Service]\nName=org.alanos.FrameRate\nExec=/usr/bin/python3 -I %s\n' \
  "$D/plasma/plasmoids/org.alanos.sysdisplay/contents/code/framerate.py" > "$D/dbus-1/services/org.alanos.FrameRate.service"
busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true
mkdir -p "$D/kwin/effects"
for e in effects/*/; do rm -rf "$D/kwin/effects/$(basename "$e")"; cp -r "$e" "$D/kwin/effects/"; done
mkdir -p "$D/kwin/scripts"
cp -r scripts/alanos_workspace "$D/kwin/scripts/"
cfg kwinrc Plugins alanos_workspaceEnabled true
install -D -m 755 setup/qt-dbus "$D/alanos/bin/qt-dbus"
install -D -m 755 setup/alanos-software "$D/alanos/bin/alanos-software"
python3 -I setup/logo.py
./setup/modes.sh install   # Night Light, Focus and Game modes, wallpaper accent, Quick Look
echo "Installed theme, colours, Global Theme, window decoration, effects and widgets."

if ((LIGHT)); then ID=AlanOSLight; LNF=org.alanos.light.desktop; ICONS=breeze
else ID=AlanOS; LNF=org.alanos.desktop; ICONS=breeze-dark; fi
# Alan-OS branding over WhiteSur or Breeze icons.
[[ -d build/icons/$ID ]] && ICONS=$ID
CURSOR=breeze_cursors
for c in WhiteSur-cursors macOS; do
  if [[ -d $D/icons/$c/cursors ]] || system_asset "icons/$c/cursors" >/dev/null; then
    CURSOR=$c
    break
  fi
done
remember kdeglobals General ColorScheme; remember plasmarc Theme name
plasma-apply-colorscheme "$ID"
plasma-apply-desktoptheme "$ID"
# Alan-OS window decoration (traffic-light buttons). The v2 Aurorae engine renders sharply on HiDPI.
AUR=org.kde.kwin.aurorae
for plugin in /usr/lib*/qt6/plugins/org.kde.kdecoration3/org.kde.kwin.aurorae.v2.so \
    /usr/lib/*/qt6/plugins/org.kde.kdecoration3/org.kde.kwin.aurorae.v2.so; do
  if [[ -f $plugin ]]; then AUR=org.kde.kwin.aurorae.v2; break; fi
done
cfg kwinrc org.kde.kdecoration2 library "$AUR"
cfg kwinrc org.kde.kdecoration2 theme "__aurorae__svg__$ID"
cfg kwinrc org.kde.kdecoration2 ButtonsOnLeft XIA
cfg kwinrc org.kde.kdecoration2 ButtonsOnRight ""
cfg kwinrc org.kde.kdecoration2 BorderSize None
cfg kwinrc org.kde.kdecoration2 BorderSizeAuto false
cfg kdeglobals Icons Theme "$ICONS"
[[ -x /usr/lib/plasma-changeicons ]] && /usr/lib/plasma-changeicons "$ICONS" >/dev/null 2>&1 || true
remember kcminputrc Mouse cursorTheme
plasma-apply-cursortheme "$CURSOR" >/dev/null 2>&1 || cfg kcminputrc Mouse cursorTheme "$CURSOR"
cfg kdeglobals KDE LookAndFeelPackage "$LNF"
cfg ksplashrc KSplash Theme "$LNF"
cfg ksplashrc KSplash Engine KSplashQML
# Plasma's light/dark switching uses these two
cfg kdeglobals KDE DefaultLightLookAndFeel org.alanos.light.desktop
cfg kdeglobals KDE DefaultDarkLookAndFeel org.alanos.desktop
./setup/kwin-and-desktop.sh
./setup/lockscreen.sh install "$ID"
if ((LIGHT)); then ./setup/terminal-colors.sh --light; else ./setup/terminal-colors.sh; fi
[[ ! -f $ALANOS_CONFIG/systemd/user/alanos-dock.service ]] || ./setup/dock-colors.sh   # Crystal Dock in use
./setup/mangohud-log.sh undo   # earlier versions read the frame rate from MangoHud

if ((LAYOUT)); then
  read -r -p "Replace ALL current panels with the Alan-OS layout? [y/N] " ok
  if [[ $ok == [yY] ]]; then
    systemctl --user restart plasma-plasmashell
    ./setup/panels.sh --backup
    for _ in {1..30}; do
      alanos_qdbus org.kde.plasmashell /PlasmaShell >/dev/null 2>&1 && break
      sleep 0.2
    done
    alanos_qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
      "$(cat lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js)"
    echo "Layout applied. Run ./install.sh --restore-panels to restore your original panels."
  fi
else
  systemctl --user restart plasma-plasmashell
fi
echo "Alan-OS applied. Fonts and shortcuts fully take effect at next login."
echo "Optional: setup/sysdisplay.sh puts a live system display on your right monitor."
[[ -e /etc/modules-load.d/alanos-drivetemp.conf ]] ||
  echo "Optional: setup/drive-temps.sh lets the System Display show SATA drive temperatures."
[[ -e /etc/udev/rules.d/49-alanos-cpu-power.rules ]] ||
  echo "Optional: setup/cpu-power.sh lets the System Display show the CPU's power use."
[[ -f $ALANOS_STATE/login-dm ]] ||
  echo "Optional: setup/login.sh switches the login screen to Plasma Login Manager in Alan-OS colours."
