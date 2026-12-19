#!/bin/bash
# Take out the MangoHud log that earlier Alan-OS versions turned on for the System Display's frame
# rate (KWin counts frames now), and switch your own log settings back on if --take-over had
# switched them off. ./install.sh and ./install.sh --uninstall run it.
#   setup/mangohud-log.sh undo
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
CONF=$ALANOS_CONFIG/MangoHud/MangoHud.conf
BEGIN="# >>> Alan-OS: frame rate for the System Display (setup/mangohud-log.sh) >>>"
END="# <<< Alan-OS: frame rate for the System Display <<<"
OFF="# off for the System Display (setup/mangohud-log.sh): "
# the file without our block
unblocked() { awk -v b="$BEGIN" -v e="$END" '$0 == b { skip = 1; next } skip && $0 == e { skip = 0; next } !skip' "$CONF"; }
# replace the file's contents in place, keeping its permissions
rewrite() { local t; t=$(mktemp); cat > "$t"; cat "$t" > "$CONF"; rm -f "$t"; }

[[ ${1:-} == undo ]] || { echo "usage: setup/mangohud-log.sh undo"; exit 2; }
if [[ -f $CONF ]] && grep -qxF -- "$BEGIN" "$CONF"; then
  unblocked | rewrite
  echo "MangoHud: frame-rate log turned off."
fi
if [[ -f $CONF ]] && grep -qF -- "$OFF" "$CONF"; then
  awk -v off="$OFF" 'index($0, off) == 1 { $0 = substr($0, length(off) + 1) } { print }' "$CONF" | rewrite
  echo "MangoHud: your own log settings are back on."
fi
rm -rf "/tmp/alanos-mangohud-$(id -u)"
