#!/bin/bash
# Night Light, Focus mode, Game mode, wallpaper accent, Quick Look and Edit Dock. Run by install.sh.
#   setup/modes.sh [install|undo]
set -euo pipefail
cd "$(dirname "$0")"
source lib.sh
bin=$ALANOS_DATA/alanos/bin
units=$ALANOS_CONFIG/systemd/user
menu=$ALANOS_DATA/kio/servicemenus/alanos-quicklook.desktop
dbus=$ALANOS_DATA/dbus-1/services/org.alanos.GameMode.service
dolphin=$ALANOS_DATA/kxmlgui5/dolphin/dolphinui.rc
reload_bus() { busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus ReloadConfig >/dev/null 2>&1 || true; }

if [[ ${1:-install} == undo ]]; then
  # switch everything off first, so nothing stays dimmed, silenced or tinted
  systemctl --user stop alanos-focus.service 2>/dev/null || true
  pid=$(busctl --user call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus \
    GetConnectionUnixProcessID s org.alanos.GameMode 2>/dev/null | cut -d' ' -f2) || pid=
  [[ -z $pid ]] || kill "$pid" 2>/dev/null || true
  [[ -x $bin/alanos-mode ]] && "$bin/alanos-mode" restore || true
  [[ -x $bin/alanos-accent ]] && "$bin/alanos-accent" off || true
  state=$ALANOS_STATE/nightlight
  if [[ -f $state ]]; then echo "on 0" > "$state"; "$bin/alanos-nightlight" tick || true; fi
  systemctl --user disable -q --now alanos-modes-restore.service 2>/dev/null || true
  [[ -f $dolphin ]] && python3 -I modes/dolphin-space.py "$dolphin" undo
  rm -f "$units"/alanos-{focus,modes-restore,accent}.service "$units/alanos-accent.path" "$menu" "$dbus"
  rm -f "$bin"/alanos-{nightlight,mode,focus,accent,quicklook,dock-edit}
  rm -rf "$ALANOS_DATA/alanos/quicklook" "$ALANOS_DATA/alanos/dockedit" "$ALANOS_DATA/kwin/scripts/alanos_gamemode"
  systemctl --user daemon-reload; reload_bus
  exit 0
fi

mkdir -p "$bin" "$units" "${menu%/*}" "${dbus%/*}" "$ALANOS_DATA/kwin/scripts"
install -m 755 modes/alanos-{nightlight,mode,focus,accent,quicklook,dock-edit} "$bin/"
install -m 755 qt-dbus "$bin/qt-dbus"
for d in quicklook dockedit; do rm -rf "$ALANOS_DATA/alanos/$d"; cp -r "modes/$d" "$ALANOS_DATA/alanos/$d"; done
rm -rf "$ALANOS_DATA/kwin/scripts/alanos_gamemode"; cp -r ../scripts/alanos_gamemode "$ALANOS_DATA/kwin/scripts/"
fill() { sed -e "s|@BIN@|$bin|g" -e "s|@CONFIG@|$ALANOS_CONFIG|g" "$1" > "$2"; }
for u in alanos-focus.service alanos-modes-restore.service alanos-accent.path alanos-accent.service; do fill "modes/$u" "$units/$u"; done
fill modes/alanos-quicklook.desktop "$menu"; chmod 755 "$menu"   # KDE ignores a user's service menu that isn't executable
printf '[D-BUS Service]\nName=org.alanos.GameMode\nExec=/usr/bin/python3 -I %s game\n' "$bin/alanos-mode" > "$dbus"
reload_bus
systemctl --user daemon-reload
systemctl --user enable -q alanos-modes-restore.service
python3 -I modes/dolphin-space.py "$dolphin" apply
cfg kwinrc Plugins alanos_gamemodeEnabled true
# Night Light: warm enough to see, on the sunset schedule, unless you've already chosen
[[ -n $(kreadconfig6 --file kwinrc --group NightColor --key NightTemperature) ]] || cfg kwinrc NightColor NightTemperature 3400
[[ -n $(kreadconfig6 --file kwinrc --group NightColor --key Active) ]] || cfg kwinrc NightColor Active true
alanos_qdbus org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
