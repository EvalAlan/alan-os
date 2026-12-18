#!/bin/bash
# Alan-OS login screen: switch to Plasma Login Manager with your Alan-OS colours, fonts and cursor.
#   setup/login.sh             install (asks first), copy settings, switch at the next boot
#   setup/login.sh --dry-run   show what would happen, change nothing
#   setup/login.sh undo        switch back to the login screen you had before
# Options: --yes (don't ask), --no-pacman (don't offer to install the package)
# Nothing is stopped or restarted: the change takes effect after a reboot.
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
PLM=plasmalogin.service
PLM_HOME=${PLM_HOME:-/var/lib/plasmalogin}
FONT_DIR=${ALANOS_FONT_DIR:-/usr/local/share/fonts/alanos}
LIBEXEC=${ALANOS_LIBEXEC:-/usr/local/libexec}
POLKIT_DIR=${ALANOS_POLKIT_DIR:-/etc/polkit-1/rules.d}
HELPER=$LIBEXEC/alanos-login-wallpaper
RULE=$POLKIT_DIR/49-alanos-login-wallpaper.rules
STATE=$ALANOS_STATE/login-dm
UNDO=0 DRY=0 YES=0 PACMAN=1
for a in "$@"; do case $a in
  undo) UNDO=1 ;; --dry-run|-n) DRY=1 ;; --yes|-y) YES=1 ;; --no-pacman) PACMAN=0 ;;
  *) echo "unknown option: $a" >&2; exit 2 ;;
esac; done
run() { if ((DRY)); then printf '    would run: %s\n' "$*"; else "$@"; fi; }
ask() { ((YES || DRY)) && return 0; local a; read -r -p "$1 [Y/n] " a; [[ $a != [nN]* ]]; }
unit_exists() { [[ -n $(systemctl list-unit-files --no-legend "$1" 2>/dev/null) ]]; }
current_dm() { systemctl show -p Id --value display-manager.service 2>/dev/null; }
recovery() {
  cat <<MSG
If the login screen doesn't appear after a reboot:
  1. Press Ctrl+Alt+F3 and log in with your username and password.
  2. Run: sudo systemctl enable --force ${1:-cosmic-greeter.service}
  3. Run: sudo reboot
MSG
}

if ((UNDO)); then
  [[ -f $STATE ]] || { echo "Alan-OS didn't change the login screen; nothing to undo."; exit 0; }
  dm=$(<"$STATE")
  if ! unit_exists "$dm"; then
    echo "The login screen you had before ($dm) is no longer installed, so it can't be switched back." >&2
    echo "Install it or another one, then enable it. Plasma Login Manager stays enabled for now." >&2
    recovery "$dm" >&2
    exit 1
  fi
  echo "Switching the login screen back to $dm (needs sudo). It takes effect after a reboot."
  ask "Switch back now?" || exit 0
  run sudo systemctl disable "$PLM"
  run sudo systemctl enable "$dm"
  [[ -x $HELPER ]] && run sudo "$HELPER" --reset
  run sudo rm -f "$HELPER" "$RULE"
  ((DRY)) || rm -f "$STATE"
  exit 0
fi

# 1. Plasma Login Manager installed?
if ! unit_exists "$PLM"; then
  if ((PACMAN)) && command -v pacman >/dev/null; then
    ask "Install Plasma Login Manager (sudo pacman -S plasma-login-manager)?" || exit 0
    run sudo pacman -S --needed plasma-login-manager
  fi
  if ! unit_exists "$PLM" && ! ((DRY)); then
    echo "Plasma Login Manager isn't installed. Install the plasma-login-manager package from your"
    echo "distribution, then run setup/login.sh again. Nothing was changed."
    exit 0
  fi
fi

# 2. Remember the login screen in use now (only the first time)
dm=$(current_dm)
if [[ ! -f $STATE && -n $dm && $dm != "$PLM" ]]; then
  ((DRY)) || { mkdir -p "$ALANOS_STATE"; printf '%s\n' "$dm" > "$STATE"; }
fi
orig=$( [[ -f $STATE ]] && cat "$STATE" || printf '%s' "$dm" )

# 3. Colours, accent, fonts and cursor for the login screen
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
python3 -I setup/login/greeter-config.py "$ALANOS_CONFIG" "$TMP/config"
echo "Copying your Alan-OS colours, fonts and cursor to the login screen (needs sudo)."
for f in kdeglobals kcminputrc; do
  run sudo install -D -m 644 "$TMP/config/$f" "$PLM_HOME/.config/$f"
done
run sudo chown -R plasmalogin:plasmalogin "$PLM_HOME/.config"
# Fonts installed only for you aren't visible to the login screen: copy those families system-wide.
fonts=$(sed -n 's/^\(font\|fixed\)=\([^,]*\),.*/\2/p' "$TMP/config/kdeglobals" | sort -u)
while IFS= read -r fam; do
  [[ -n $fam ]] || continue
  mapfile -t files < <(fc-list ":family=$fam" file 2>/dev/null | sed 's/: *$//' | grep "^$ALANOS_DATA/fonts/" || true)
  ((${#files[@]})) || continue
  echo "- font $fam: copying to $FONT_DIR"
  run sudo install -D -m 644 -t "$FONT_DIR" "${files[@]}"
  run sudo fc-cache -f "$FONT_DIR"
done <<< "$fonts"

# 4. Wallpaper: a small helper copies the current span tile; wallpaper-span calls it on each change
echo "Installing the login wallpaper helper and a polkit rule that lets only $(id -un) run it."
run sudo install -D -m 755 -o root -g root setup/login/alanos-login-wallpaper "$HELPER"
sed -e "s|@USER@|$(id -un)|g" -e "s|@HELPER@|$HELPER|g" setup/login/49-alanos-login-wallpaper.rules > "$TMP/rule"
run sudo install -D -m 644 -o root -g root "$TMP/rule" "$POLKIT_DIR/49-alanos-login-wallpaper.rules"
img=$(kreadconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image 2>/dev/null || true)
img=${img#file://}
if [[ -f $img ]] && ! ((DRY)); then
  sudo "$HELPER" "$img" >/dev/null || echo "  (couldn't set the login wallpaper from $img)"
fi

# 5. Switch (takes effect after a reboot)
echo
recovery "$orig"
echo
if [[ $dm == "$PLM" ]]; then echo "Plasma Login Manager is already the login screen."; exit 0; fi
ask "Use Plasma Login Manager instead of ${dm:-the current login screen} from the next boot?" || exit 0
[[ -n $dm ]] && run sudo systemctl disable "$dm"
run sudo systemctl enable "$PLM"
((DRY)) || echo "Done. Plasma Login Manager will show at the next boot. Undo: setup/login.sh undo"
