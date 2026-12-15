#!/bin/bash
# Install and apply Alan-OS for the current user.
#   ./install.sh            build, install, apply colours/theme/settings (keeps your panels)
#   ./install.sh --layout   also rebuild the menu bars and dock from the theme layout
#   ./install.sh --light    use Alan-OS Light (default is the dark variant)
#   ./install.sh --check    only list missing packages
set -euo pipefail
cd "$(dirname "$0")"
LAYOUT=0; CHECK=0; LIGHT=0
for a in "$@"; do case "$a" in
  --layout) LAYOUT=1 ;; --check) CHECK=1 ;; --light) LIGHT=1 ;; --dark) LIGHT=0 ;;
  *) echo "unknown option: $a"; exit 2 ;; esac; done

missing=()
for p in plasma-desktop kdeplasma-addons spectacle appmenu-gtk-module kwin-effect-rounded-corners-git; do
  pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p")
done
fonts=$(fc-list : family); grep -qi '^Inter' <<<"$fonts" || missing+=("inter-font")
if ((${#missing[@]})); then
  echo "Missing (optional but recommended): ${missing[*]}"
  echo "  rounded corners: the AUR package kwin-effect-rounded-corners-git matches the installed KWin best"
fi
((CHECK)) && exit 0

./build.sh
D=~/.local/share
mkdir -p "$D/plasma/desktoptheme" "$D/color-schemes" "$D/plasma/look-and-feel" "$D/plasma/plasmoids"
for t in build/plasma/desktoptheme/*/; do rm -rf "$D/plasma/desktoptheme/$(basename "$t")"; cp -r "$t" "$D/plasma/desktoptheme/"; done
cp build/color-schemes/*.colors "$D/color-schemes/"
for l in lookandfeel/*/; do rm -rf "$D/plasma/look-and-feel/$(basename "$l")"; cp -r "$l" "$D/plasma/look-and-feel/"; done
for w in widgets/*/; do
  n=$(basename "$w"); rm -rf "$D/plasma/plasmoids/$n"; cp -r "$w" "$D/plasma/plasmoids/$n"
done
echo "Installed theme, colours, Global Theme and widgets."

if ((LIGHT)); then ID=AlanOSLight; LNF=org.alanos.light.desktop; ICONS=breeze
else ID=AlanOS; LNF=org.alanos.desktop; ICONS=breeze-dark; fi
plasma-apply-colorscheme "$ID"
plasma-apply-desktoptheme "$ID"
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.breeze
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme Breeze
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ""
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSize None
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSizeAuto false
kwriteconfig6 --file kdeglobals --group Icons --key Theme "$ICONS"
kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage "$LNF"
# Plasma's light/dark switching uses these two
kwriteconfig6 --file kdeglobals --group KDE --key DefaultLightLookAndFeel org.alanos.light.desktop
kwriteconfig6 --file kdeglobals --group KDE --key DefaultDarkLookAndFeel org.alanos.desktop
./setup/kwin-and-desktop.sh

if ((LAYOUT)); then
  read -r -p "Replace ALL current panels with the Alan-OS layout? [y/N] " ok
  if [[ $ok == [yY] ]]; then
    cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc ~/.config/plasma-org.kde.plasma.desktop-appletsrc.bak-alanos
    systemctl --user restart plasma-plasmashell; sleep 6
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript \
      "$(cat lookandfeel/org.alanos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js)"
    echo "Layout applied (old panels saved to plasma-org.kde.plasma.desktop-appletsrc.bak-alanos)."
  fi
else
  systemctl --user restart plasma-plasmashell
fi
echo "Alan-OS applied. Fonts and shortcuts fully take effect at next login."
