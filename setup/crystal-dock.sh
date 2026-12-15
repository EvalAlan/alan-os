#!/bin/bash
# Use Crystal Dock (macOS-style magnification) instead of the Plasma dock.
# Needs: paru -S crystal-dock-git   (the -bin build can't load CachyOS's Qt)
#   setup/crystal-dock.sh          install config, remove the Plasma bottom dock, start Crystal Dock
#   setup/crystal-dock.sh --undo   stop Crystal Dock, remove its autostart, rebuild the Plasma dock
set -euo pipefail
cd "$(dirname "$0")"
q() { qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1"; }
if [[ ${1:-} == --undo ]]; then
  pkill -x crystal-dock || true
  rm -f ~/.config/autostart/crystal-dock.desktop
  # re-create just the dock part of the Alan-OS layout
  js=$(sed -n '/^var dock = new Panel/,$p' ../lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js)
  head=$(sed -n '1,/^function set/{p}' ../lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js; sed -n '/^function set/,/^}/p' ../lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js | tail -n +2)
  q "$head
$js"
  echo "Plasma dock restored."; exit 0
fi
command -v crystal-dock >/dev/null || { echo "Install it first: paru -S crystal-dock-git"; exit 1; }
mkdir -p ~/.config/crystal-dock/KDE ~/.config/autostart
cp crystal-dock/appearance.conf ~/.config/crystal-dock/KDE/
[[ -f ~/.config/crystal-dock/KDE/panel_1.conf ]] || cp crystal-dock/panel_1.conf ~/.config/crystal-dock/KDE/   # keeps your pinned apps
cp crystal-dock/crystal-dock.desktop ~/.config/autostart/
q 'panels().forEach(function(p){ if (p.location == "bottom") p.remove(); })'
pkill -x crystal-dock || true; sleep 1
setsid -f crystal-dock >/dev/null 2>&1
echo "Crystal Dock running on screen 0. To move it or change the pinned apps, edit ~/.config/crystal-dock/KDE/panel_1.conf (screen=, launchers=)."
