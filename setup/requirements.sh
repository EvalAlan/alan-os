# What Alan-OS needs, which feature each part is for, and the Arch package it comes in.
# Sourced by install.sh after lib.sh. Other distributions just get the list.

have() {   # have KIND NAME
  local p
  case $1 in
    cmd) command -v "$2" >/dev/null ;;
    asset) system_asset "$2" >/dev/null ;;
    qdbus) alanos_qdbus --locate >/dev/null 2>&1 ;;
    magick) command -v magick >/dev/null || command -v convert >/dev/null ;;
    gi) /usr/bin/python3 -I -c 'import gi; from gi.repository import Gio, GLib' 2>/dev/null ;;
    qmltool) command -v qml6 >/dev/null || command -v qml-qt6 >/dev/null || [[ -x /usr/lib/qt6/bin/qml ]] ;;
    qml) for p in /usr/lib*/qt6/qml/"$2" /usr/lib/*/qt6/qml/"$2"; do [[ -d $p ]] && return 0; done; return 1 ;;
    plugin) compgen -G "/usr/lib*/qt6/plugins/$2" >/dev/null || compgen -G "/usr/lib/*/qt6/plugins/$2" >/dev/null ;;
    font) command -v fc-list >/dev/null && grep -qi "^$2" <<<"$(fc-list : family)" ;;
    icons) [[ -d $ALANOS_DATA/icons/$2 || -d $HOME/.icons/$2 ]] || system_asset "icons/$2" >/dev/null ;;
  esac
}

# level | kind | name | what to call it | Arch package | what it's for
# need: can't install without it. want: that feature won't work. look: nicer with it (AUR, so only mentioned).
requirements() {
  cat <<'L'
need|cmd|python3|Python 3|python|installing
need|cmd|gzip|gzip|gzip|installing
need|cmd|systemctl|systemd|systemd|installing
need|cmd|plasmashell|KDE Plasma 6|plasma-workspace|installing
need|cmd|plasma-apply-colorscheme|plasma-apply-colorscheme|plasma-workspace|installing
need|cmd|plasma-apply-desktoptheme|plasma-apply-desktoptheme|plasma-workspace|installing
need|cmd|kreadconfig6|kreadconfig6|kconfig|installing
need|cmd|kwriteconfig6|kwriteconfig6|kconfig|installing
need|qdbus||Qt D-Bus client|qt6-tools|installing
need|magick||ImageMagick|imagemagick|installing
need|asset|plasma/desktoptheme/default/widgets/panel-background.svgz|Breeze desktop theme|libplasma|installing
need|asset|color-schemes/BreezeDark.colors|BreezeDark color scheme|breeze|installing
need|asset|color-schemes/BreezeLight.colors|BreezeLight color scheme|breeze|installing
want|gi||Python GObject bindings|python-gobject|Focus and Game mode
want|cmd|busctl|busctl|systemd|Night Light, Focus and Game mode
want|cmd|kscreen-doctor|kscreen-doctor|libkscreen|Game mode
want|qmltool||Qt's qml6 tool|qt6-declarative|Quick Look and Edit Dock
want|cmd|notify-send|notify-send|libnotify|alerts and messages
want|qml|QtMultimedia|Qt Multimedia|qt6-multimedia|sound and video in Quick Look
want|qml|QtQuick/Pdf|Qt PDF|qt6-webengine|PDFs in Quick Look
want|qml|Qt5Compat/GraphicalEffects|Qt 5 Compat effects|qt6-5compat|Control Centre
want|qml|org/kde/plasma/networkmanagement|Plasma network module|plasma-nm|Control Centre
want|qml|org/kde/plasma/private/volume|Plasma volume module|plasma-pa|Control Centre
want|qml|org/kde/plasma/private/bluetooth|Plasma Bluetooth module|bluedevil|Control Centre
want|qml|org/kde/plasma/private/batterymonitor|Plasma power module|powerdevil|Stay Awake and Control Centre
want|qml|org/kde/ksysguard/sensors|KDE system sensors|libksysguard|System Display
want|plugin|org.kde.kdecoration3/org.kde.kwin.aurorae*|Aurorae|aurorae|window title bars
want|cmd|rsvg-convert|rsvg-convert|librsvg|sharp SVG logos
want|cmd|spectacle|Spectacle|spectacle|screenshot shortcuts
want|cmd|fc-list|fontconfig|fontconfig|finding the Inter font
want|font|Inter|Inter font|inter-font|the macOS-like font
look|icons|WhiteSur-dark|WhiteSur icons|whitesur-icon-theme|macOS-style icons (Breeze otherwise)
look|icons|WhiteSur-cursors|WhiteSur cursors|whitesur-cursor-theme-git|macOS-style pointer (Breeze otherwise)
L
}

# missing LEVEL   -- the lines of that level that aren't installed
missing() {
  local level kind name label pkg why
  while IFS='|' read -r level kind name label pkg why; do
    [[ $level == "$1" ]] || continue
    have "$kind" "$name" || printf '%s|%s|%s\n' "$label" "$pkg" "$why"
  done < <(requirements)
}

# show TITLE LINES
show() {
  local label pkg why
  [[ -n $2 ]] || return 0
  printf '%s\n' "$1"
  while IFS='|' read -r label pkg why; do
    if on_arch; then printf '  %s, for %s (package %s)\n' "$label" "$why" "$pkg"
    else printf '  %s, for %s\n' "$label" "$why"; fi
  done <<<"$2"
}

on_arch() { command -v pacman >/dev/null; }
interactive() { [[ -t 0 && -t 1 ]]; }
ask() { local a=; read -r -p "$1 [y/N] " a || true; [[ $a == [yY]* ]]; }

# check_requirements [offer]   -- report what's missing; with "offer", ask to install it. Fails if a needed part is missing.
check_requirements() {
  local need want look pkgs
  need=$(missing need); want=$(missing want)
  show "Missing, and needed to install:" "$need"
  show "Missing, so these features won't work:" "$want"
  if [[ ${1:-} == offer && -n $need$want ]] && on_arch && interactive; then
    mapfile -t pkgs < <(printf '%s\n' "$need" "$want" | cut -d'|' -f2 | grep . | sort -u)
    if ask "Install them now (sudo pacman -S --needed ${pkgs[*]})?"; then
      # no -y: refreshing the package list without a full upgrade can break an Arch system
      sudo pacman -S --needed "${pkgs[@]}" ||
        echo "pacman couldn't install them. If it couldn't download them, update your system first (sudo pacman -Syu), then run this again."
      hash -r
      need=$(missing need); want=$(missing want)
      show "Still missing, and needed to install:" "$need"
      show "Still missing, so these features won't work:" "$want"
    fi
  fi
  if [[ ${1:-} != offer ]]; then
    look=$(missing look)
    show "Optional looks, from the AUR on Arch:" "$look"
    have cmd crystal-dock || echo "Optional: Crystal Dock, a dock that zooms on hover. ./install.sh --dock sets it up."
  fi
  [[ -z $need ]]
}

# install_crystal_dock   -- make sure the crystal-dock program is there, asking the AUR helper if it isn't
install_crystal_dock() {
  local helper
  have cmd crystal-dock && return 0
  if ! on_arch; then
    echo "Install Crystal Dock for your distribution, then run setup/crystal-dock.sh."; return 1
  fi
  for helper in paru yay; do
    command -v "$helper" >/dev/null || continue
    "$helper" -S --needed crystal-dock-git || true
    hash -r
    have cmd crystal-dock && return 0
    echo "Crystal Dock wasn't installed. Try again with ./install.sh --dock."; return 1
  done
  echo "Crystal Dock is in the AUR (crystal-dock-git). Install it with an AUR helper such as paru, then run setup/crystal-dock.sh."
  return 1
}
