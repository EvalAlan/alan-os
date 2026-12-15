#!/bin/bash
# Mac-style Super shortcuts (Super+C copy, Super+V paste, ...) via keyd.
#   setup/mac-keys.sh        install keyd, config, terminal overrides; start everything
#   setup/mac-keys.sh undo   remove the Alan-OS keyd config and stop keyd
# Note: keyd works below the desktop, so the Super->Ctrl mapping also applies in any other
# desktop session you log into, but the terminal overrides (app.conf) only run in Plasma.
set -euo pipefail
cd "$(dirname "$0")"
stop_mapper() { for p in $(pgrep -x python3 || true); do grep -q keyd-application-mapper /proc/$p/cmdline 2>/dev/null && kill "$p"; done; }
if [[ ${1:-} == undo ]]; then
  stop_mapper
  rm -f ~/.config/autostart/keyd-app-mapper.desktop ~/.config/keyd/app.conf
  sudo rm -f /etc/keyd/alanos.conf
  sudo systemctl disable --now keyd
  echo "Mac-style keys removed (keyd stopped). Run setup/omarchy-keys.sh again to refresh KDE keys if needed."
  exit 0
fi
if ! command -v keyd >/dev/null; then
  if command -v pacman >/dev/null; then sudo pacman -S --needed keyd
  else echo "Install keyd first (https://github.com/rvaiya/keyd)"; exit 1; fi
fi
sudo install -m 644 mac-keys/alanos.conf /etc/keyd/alanos.conf
sudo keyd check /etc/keyd/alanos.conf
id -nG | grep -qw keyd || sudo usermod -aG keyd "$USER"
mkdir -p ~/.config/keyd ~/.config/autostart
cat mac-keys/app.conf ~/.config/alanos/keyd-app.local.conf > ~/.config/keyd/app.conf 2>/dev/null || cp mac-keys/app.conf ~/.config/keyd/app.conf
cp mac-keys/keyd-app-mapper.desktop ~/.config/autostart/
sudo systemctl enable --now keyd
sudo keyd reload
stop_mapper
# Start the terminal mapper now; group membership needs a new login, so borrow it via sudo.
sudo -u "$USER" -g keyd env HOME="$HOME" XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus" XDG_CURRENT_DESKTOP=KDE \
  KDE_SESSION_VERSION=6 KDE_FULL_SESSION=true keyd-application-mapper -d >/dev/null 2>&1 || true
echo "Mac-style keys on. Super+/ lists all shortcuts."
