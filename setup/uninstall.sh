#!/bin/bash
# Remove Alan-OS and put back what was there before.
#   ./install.sh --uninstall              (asks before touching your panels)
#   setup/uninstall.sh --dry-run          show what would happen, change nothing
#   setup/uninstall.sh --yes              don't ask
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
DRY=0; YES=0
for a in "$@"; do case $a in --dry-run|-n) DRY=1 ;; --yes|-y) YES=1 ;; *) echo "unknown option: $a"; exit 2 ;; esac; done
run() { if ((DRY)); then printf '    would run: %s\n' "$*"; else "$@"; fi; }
ask() { ((YES || DRY)) && return 0; local a; read -r -p "$1 [Y/n] " a; [[ $a != [nN]* ]]; }
get() { kreadconfig6 --file "$1" --group "$2" --key "$3"; }
set_() { run kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }
D=$ALANOS_DATA
((DRY)) && echo "Dry run: nothing will be changed."
echo "Removing Alan-OS..."

# 1. Optional extras
if [[ -f $ALANOS_STATE/keys-backup.json ]]; then
  echo "- Omarchy-style shortcuts: putting your old shortcuts back"
  run python3 -I setup/omarchy-keys/keys.py undo
fi
if [[ -f /etc/keyd/alanos.conf ]]; then
  echo "- Mac-style keys: removing the keyd config and stopping keyd (needs sudo)"
  run setup/mac-keys.sh undo
fi
CRYSTAL=0
if [[ -f ~/.config/autostart/crystal-dock.desktop || -f ~/.config/systemd/user/alanos-dock.service ]]; then
  echo "- Crystal Dock: stopping it and removing its autostart (the app itself stays installed)"
  CRYSTAL=1
  run setup/dock-colors.sh undo
  run systemctl --user disable --now alanos-dock.service 2>/dev/null || true
  ((DRY)) || pkill -x crystal-dock || true
  run rm -f ~/.config/autostart/crystal-dock.desktop ~/.config/systemd/user/alanos-dock.service
fi

if [[ -f $ALANOS_STATE/login-dm ]]; then
  echo "- login screen: switching back to $(cat "$ALANOS_STATE/login-dm") (needs sudo, takes effect after a reboot)"
  a=(undo); ((YES)) && a+=(--yes); ((DRY)) && a+=(--dry-run)
  setup/login.sh "${a[@]}" || echo "  Couldn't switch the login screen back; see the message above."
fi

echo "- lock screen: back to Plasma's own (from the next login)"
run setup/lockscreen.sh remove

echo "- Night Light, Focus and Game modes, wallpaper accent, Quick Look"
run setup/modes.sh undo

echo "- terminal colours"
run setup/terminal-colors.sh undo

echo "- MangoHud: the frame-rate log earlier versions turned on, if it's there"
run setup/mangohud-log.sh undo
[[ -e /etc/modules-load.d/alanos-drivetemp.conf ]] && run setup/drive-temps.sh undo
[[ -e /etc/udev/rules.d/49-alanos-cpu-power.rules ]] && run setup/cpu-power.sh undo

# 2. Panels
# The System Display sits on a desktop, which a panel restore doesn't touch. Remove it first,
# while plasmashell is still running (the restore below restarts it).
echo "- desktops: removing the System Display"
SYSJS='desktops().forEach(function (d) { d.widgets("org.alanos.sysdisplay").forEach(function (w) { w.remove(); }); });'
run alanos_qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$SYSJS" || true
RESTORED=0
if ./setup/panels.sh --has-backup && ask "Put back the panels you had before Alan-OS's layout?"; then
  run ./setup/panels.sh --restore --yes
  RESTORED=1
fi

# 3. Appearance and settings
echo "- colours, Plasma style, window buttons, splash, effects, fonts and shortcuts"
cs=$(remembered kdeglobals General ColorScheme); pt=$(remembered plasmarc Theme name)
[[ -z $cs || $cs == AlanOS* ]] && cs=BreezeDark
[[ -z $pt || $pt == AlanOS* ]] && pt=default
run plasma-apply-colorscheme "$cs"
run plasma-apply-desktoptheme "$pt"
if ((DRY)); then
  n=0; [[ -f $ALANOS_BACKUP ]] && n=$(wc -l < "$ALANOS_BACKUP"); echo "    would restore $n remembered settings"
else
  cfg_restore
fi
# Never leave anything pointing at the Alan-OS pieces removed below.
if [[ $(get kwinrc org.kde.kdecoration2 theme) == *AlanOS* ]]; then
  set_ kwinrc org.kde.kdecoration2 library org.kde.breeze
  set_ kwinrc org.kde.kdecoration2 theme Breeze
fi
if [[ $(get kdeglobals Icons Theme) == AlanOS* ]]; then
  set_ kdeglobals Icons Theme breeze-dark
fi
c=$(remembered kcminputrc Mouse cursorTheme); run plasma-apply-cursortheme "${c:-breeze_cursors}"
if [[ $(get kdeglobals KDE LookAndFeelPackage) == org.alanos* ]]; then
  set_ kdeglobals KDE LookAndFeelPackage org.kde.breezedark.desktop
fi
if [[ $(get ksplashrc KSplash Theme) == org.alanos* ]]; then
  set_ ksplashrc KSplash Theme org.kde.breeze.desktop
fi
if [[ $(get kwinrc Plugins alanos_dockzoomEnabled) == true ]]; then
  run kwriteconfig6 --file kwinrc --group Plugins --key alanos_dockzoomEnabled --delete
  run kwriteconfig6 --file kwinrc --group Plugins --key scaleEnabled --delete
fi
for k in DefaultLightLookAndFeel DefaultDarkLookAndFeel; do
  if [[ $(get kdeglobals KDE $k) == org.alanos* ]]; then
    run kwriteconfig6 --file kdeglobals --group KDE --key $k --delete
  fi
done

# 4. Files Alan-OS installed
echo "- removing the Alan-OS themes, colour schemes, Global Themes, menu widget and helpers"
run rm -rf "$D/plasma/desktoptheme/AlanOS" "$D/plasma/desktoptheme/AlanOSLight" \
  "$D/color-schemes/AlanOS.colors" "$D/color-schemes/AlanOSLight.colors" \
  "$D/plasma/look-and-feel/org.alanos.desktop" "$D/plasma/look-and-feel/org.alanos.light.desktop" \
  "$D/aurorae/themes/AlanOS" "$D/aurorae/themes/AlanOSLight" "$D/kwin/effects/alanos_dockzoom" "$D/icons/AlanOS" "$D/icons/AlanOSLight" \
  "$D/kwin/scripts/alanos_workspace" "$D/kwin/scripts/alanos_dockrecovery" "$D/alanos" \
  "$D/kwin/scripts/alanos_framerate" "$D/dbus-1/services/org.alanos.FrameRate.service" \
  "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/alanos-framerate" "${XDG_CACHE_HOME:-$HOME/.cache}/alanos/diskuse" \
  ~/.local/bin/alanos-keys ~/.local/bin/alanos-toggle-bar ~/.local/bin/alanos-toggle-idle \
  "$ALANOS_CONFIG/systemd/user/plasma-krunner.service.d/alanos-size.conf" \
  "$ALANOS_CONFIG/plasma-workspace/env/appmenu-gtk.sh"

# 5. Panels without a restore: take the Alan-OS menu out (and give back a dock if Crystal Dock was it)
JS='panels().forEach(function (p) { p.widgets("org.alanos.menu").forEach(function (w) { w.remove(); }); });'
((CRYSTAL)) && JS+=' if (!panels().some(function (p) { return p.location == "bottom"; })) {
  var d = new Panel; d.location = "bottom"; d.addWidget("org.kde.plasma.icontasks"); }'
if ((RESTORED)); then
  run rm -rf "$D/plasma/plasmoids/org.alanos.menu" "$D/plasma/plasmoids/org.alanos.awake" "$D/plasma/plasmoids/org.alanos.sysdisplay"
  run systemctl --user restart plasma-plasmashell
else
  echo "- panels: removing the Alan-OS menu from them"
  run alanos_qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$JS"
  run rm -rf "$D/plasma/plasmoids/org.alanos.menu" "$D/plasma/plasmoids/org.alanos.awake" "$D/plasma/plasmoids/org.alanos.sysdisplay"
  run systemctl --user restart plasma-plasmashell
fi

# 6. Reload
run systemctl --user daemon-reload
run systemctl --user restart plasma-krunner
run alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_workspace
run alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_dockrecovery
run alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_framerate
run alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_gamemode
run alanos_qdbus org.kde.KWin /KWin reconfigure

cat <<EOF
Alan-OS removed. Log out and back in to finish (fonts, shortcuts, splash).
Kept: the third-party widgets in $D/plasma/plasmoids (your panels may use them) and
your own settings in ~/.config/alanos.
EOF
