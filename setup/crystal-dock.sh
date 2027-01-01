#!/bin/bash
# Use Crystal Dock (macOS-style magnification) instead of the Plasma dock.
# Install Crystal Dock for your distribution before running this helper.
#   setup/crystal-dock.sh          install config, remove the Plasma bottom dock, start Crystal Dock
#   setup/crystal-dock.sh --undo   stop Crystal Dock, remove its autostart, rebuild the Plasma dock
set -euo pipefail
cd "$(dirname "$0")"
source lib.sh
script_dir=${XDG_DATA_HOME:-$HOME/.local/share}/kwin/scripts
q() { alanos_qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
if [[ ${1:-} == --undo ]]; then
  ./dock-colors.sh undo
  systemctl --user disable --now alanos-dock.service 2>/dev/null || true
  rm -f ~/.config/systemd/user/alanos-dock.service; systemctl --user daemon-reload
  kwriteconfig6 --file kwinrc --group Plugins --key alanos_dockrecoveryEnabled --delete
  alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_dockrecovery >/dev/null 2>&1 || true
  rm -rf "$script_dir/alanos_dockrecovery"
  pkill -x crystal-dock || true
  rm -f ~/.config/autostart/crystal-dock.desktop
  # re-create just the dock part of the Alan-OS layout
  js=$(sed -n '/^var dock = new Panel/,$p' ../lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js)
  head=$(sed -n '1,/^function set/{p}' ../lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js; sed -n '/^function set/,/^}/p' ../lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js | tail -n +2)
  q "$head
$js"
  echo "Plasma dock restored."; exit 0
fi
command -v crystal-dock >/dev/null || { echo "Install Crystal Dock for your distribution first."; exit 1; }
mkdir -p ~/.config/crystal-dock/KDE ~/.config/systemd/user
cp crystal-dock/appearance.conf ~/.config/crystal-dock/KDE/
[[ -f ~/.config/crystal-dock/KDE/panel_1.conf ]] || cp crystal-dock/panel_1.conf ~/.config/crystal-dock/KDE/   # keeps your pinned apps
# run as a user service that restarts it (it quits when its monitor disconnects)
rm -f ~/.config/autostart/crystal-dock.desktop
cp crystal-dock/alanos-dock.service ~/.config/systemd/user/
# Refresh Crystal Dock's screen mapping after KWin sees a topology change.
mkdir -p "$script_dir"
cp -r crystal-dock/alanos_dockrecovery "$script_dir/"
cfg kwinrc Plugins alanos_dockrecoveryEnabled true
alanos_qdbus org.kde.KWin /Scripting unloadScript alanos_dockrecovery >/dev/null 2>&1 || true
alanos_qdbus org.kde.KWin /KWin reconfigure >/dev/null
systemctl --user daemon-reload
q 'panels().forEach(function(p){ if (p.location == "bottom") p.remove(); })'
systemctl --user is-active -q alanos-dock.service || { pkill -x crystal-dock || true; sleep 1; }
./dock-colors.sh
systemctl --user enable -q alanos-dock.service
systemctl --user restart alanos-dock.service
echo "Crystal Dock running. To move it or change the pinned apps, edit ~/.config/crystal-dock/KDE/panel_1.conf (screen=, launchers=)."
