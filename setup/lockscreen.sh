#!/bin/bash
# Alan-OS lock screen: install the restyled lock screen built by build.sh, or remove it.
#   setup/lockscreen.sh install AlanOS|AlanOSLight
#   setup/lockscreen.sh remove
# The lock screen is a separate Plasma shell package (org.alanos.lockscreen) used only by the
# screen locker: KWin starts the locker, so the shell is chosen in KWin's environment and the
# desktop shell is untouched. Takes effect at the next login. Wayland sessions only.
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
ID=org.alanos.lockscreen
PKG=$ALANOS_DATA/plasma/shells/$ID
DROPIN=$ALANOS_CONFIG/systemd/user/plasma-kwin_wayland.service.d/alanos-lockscreen.conf
BUILD=${ALANOS_BUILD:-build}

remove() {
  rm -rf "$PKG" "$DROPIN"
  rmdir "$(dirname "$DROPIN")" 2>/dev/null || true
  systemctl --user daemon-reload 2>/dev/null || true
}

case ${1:-} in
  install)
    src=$BUILD/lockscreen/${2:?variant}
    if [[ ! -f $src/LockScreenUi.qml ]]; then
      remove
      echo "Lock screen: using the stock Plasma one (the Alan-OS version couldn't be built)."
      exit 0
    fi
    rm -rf "$PKG"; mkdir -p "$PKG/contents"
    cp -r "$src" "$PKG/contents/lockscreen"
    cat > "$PKG/metadata.json" <<JSON
{
    "KPackageStructure": "Plasma/Shell",
    "X-Plasma-APIVersion": "2",
    "X-KDE-ParentApp": "org.kde.plasmashell",
    "KPlugin": {"Id": "$ID", "Name": "Alan-OS Lock Screen", "Description": "Plasma's lock screen in the Alan-OS look", "Version": "1"}
}
JSON
    mkdir -p "$(dirname "$DROPIN")"
    printf '# Alan-OS: the screen locker (started by KWin) uses the Alan-OS lock screen.\n[Service]\nEnvironment=PLASMA_DEFAULT_SHELL=%s\n' "$ID" > "$DROPIN"
    systemctl --user daemon-reload 2>/dev/null || true
    echo "Lock screen: Alan-OS (from the next login)."
    ;;
  remove) remove ;;
  *) echo "usage: setup/lockscreen.sh install VARIANT | remove" >&2; exit 2 ;;
esac
