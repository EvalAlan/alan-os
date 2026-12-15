#!/bin/bash
# Alan-OS colours for Ghostty, Konsole, kitty and Alacritty (whichever are installed).
#   setup/terminal-colors.sh [--light]   install and switch them on (run by ./install.sh)
#   setup/terminal-colors.sh undo        switch them off again
# Your own settings still win: anything you set after the theme line (e.g. a font colour) stays.
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
MARK="# Alan-OS terminal colours (setup/terminal-colors.sh)"
CFG=${XDG_CONFIG_HOME:-$HOME/.config}
VAR=AlanOS; [[ ${1:-} == --light ]] && VAR=AlanOSLight
has() { command -v "$1" >/dev/null; }
# drop the marker line and the line after it
unmark() { [[ -f $1 ]] || return 0
  unmarked "$1" > "$1.tmp" && mv "$1.tmp" "$1"; [[ -s $1 ]] || rm -f "$1"; }
unmarked() { awk -v m="$MARK" 'skip { skip = 0; next } $0 == m { skip = 1; next } { print }' "$1"; }
prepend() { local f=$1 line=$2; mkdir -p "$(dirname "$f")"; unmark "$f"; touch "$f"
  printf '%s\n%s\n' "$MARK" "$line" | cat - "$f" > "$f.tmp" && mv "$f.tmp" "$f"; }

GHOSTTY=$CFG/ghostty/config.ghostty; [[ -f $CFG/ghostty/config && ! -f $GHOSTTY ]] && GHOSTTY=$CFG/ghostty/config
if [[ ${1:-} == undo ]]; then
  unmark "$GHOSTTY"; unmark "$CFG/kitty/kitty.conf"; unmark "$CFG/alacritty/alacritty.toml"
  rm -f "$CFG/ghostty/themes/Alan-OS" "$CFG/ghostty/themes/Alan-OS Light" \
    "$CFG"/kitty/themes/AlanOS*.conf "$CFG"/alacritty/themes/AlanOS*.toml \
    "${XDG_DATA_HOME:-$HOME/.local/share}"/konsole/AlanOS*.colorscheme \
    "${XDG_DATA_HOME:-$HOME/.local/share}/konsole/Alan-OS.profile"
  echo "Alan-OS terminal colours removed."; exit 0
fi
[[ -d build/terminals ]] || ./build.sh >/dev/null
T=build/terminals; done_=()

if has ghostty; then
  mkdir -p "$CFG/ghostty/themes"; cp "$T/ghostty/"* "$CFG/ghostty/themes/"
  if [[ -f $GHOSTTY ]] && unmarked "$GHOSTTY" | grep -qE '^\s*theme\s*='; then
    echo "Ghostty: you already pick a theme; use 'theme = light:Alan-OS Light,dark:Alan-OS' to switch."
  else
    # follows Plasma's light/dark setting
    prepend "$GHOSTTY" "theme = light:Alan-OS Light,dark:Alan-OS"; done_+=(Ghostty)
  fi
fi
D=${XDG_DATA_HOME:-$HOME/.local/share}/konsole
mkdir -p "$D"; cp "$T/konsole/"*.colorscheme "$D/"
if has konsole; then
  printf '[Appearance]\nColorScheme=%s\n\n[General]\nName=Alan-OS\nParent=FALLBACK/\n' "$VAR" > "$D/Alan-OS.profile"
  if [[ -z $(kreadconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile) ]]; then
    cfg konsolerc "Desktop Entry" DefaultProfile Alan-OS.profile
  fi
  done_+=(Konsole)
fi
if has kitty; then
  mkdir -p "$CFG/kitty/themes"; cp "$T/kitty/"*.conf "$CFG/kitty/themes/"
  prepend "$CFG/kitty/kitty.conf" "include themes/$VAR.conf"; done_+=(kitty)
fi
if has alacritty; then
  mkdir -p "$CFG/alacritty/themes"; cp "$T/alacritty/"*.toml "$CFG/alacritty/themes/"
  A=$CFG/alacritty/alacritty.toml
  if [[ -f $A ]] && unmarked "$A" | grep -qE '^\s*(\[general\]|import\s*=)'; then
    echo "Alacritty: add \"$CFG/alacritty/themes/$VAR.toml\" to general.import in $A."
  else
    prepend "$A" "general.import = [\"$CFG/alacritty/themes/$VAR.toml\"]"; done_+=(Alacritty)
  fi
fi
echo "Terminal colours: ${done_[*]:-none switched on} (open a new window to see them)."
