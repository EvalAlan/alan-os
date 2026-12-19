#!/bin/bash
# Turn on MangoHud's log so the System Display can show a game's frame rate.
#   setup/mangohud-log.sh          add the log lines to MangoHud.conf (run by ./install.sh)
#   setup/mangohud-log.sh --take-over   the same, switching off your own log settings (GOverlay's
#                                       benchmark log, for one) so the System Display's log wins
#   setup/mangohud-log.sh undo     take them out again, and switch your own back on
# The log goes to /tmp/alanos-mangohud-<uid>: /tmp is in RAM, and unlike /run/user it is shared
# into Steam's runtime container, where Proton games run. The System Display makes that folder
# and deletes logs not written for an hour. MangoHud shows a small dot
# in its HUD while it logs.
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
CONF=$ALANOS_CONFIG/MangoHud/MangoHud.conf
BEGIN="# >>> Alan-OS: frame rate for the System Display (setup/mangohud-log.sh) >>>"
END="# <<< Alan-OS: frame rate for the System Display <<<"
LOGS=/tmp/alanos-mangohud-$(id -u)
OFF="# off for the System Display (setup/mangohud-log.sh): "
OWN='^[[:space:]]*(output_folder|autostart_log|log_interval|log_duration)[[:space:]]*='
# the file without our block
unblocked() { awk -v b="$BEGIN" -v e="$END" '$0 == b { skip = 1; next } skip && $0 == e { skip = 0; next } !skip' "$CONF"; }
# replace the file's contents in place, keeping its permissions
rewrite() { local t; t=$(mktemp); cat > "$t"; cat "$t" > "$CONF"; rm -f "$t"; }

if [[ ${1:-} == undo ]]; then
  if [[ -f $CONF ]] && grep -qxF -- "$BEGIN" "$CONF"; then
    unblocked | rewrite
    echo "MangoHud: frame-rate log turned off."
  fi
  if [[ -f $CONF ]] && grep -qF -- "$OFF" "$CONF"; then
    awk -v off="$OFF" 'index($0, off) == 1 { $0 = substr($0, length(off) + 1) } { print }' "$CONF" | rewrite
    echo "MangoHud: your own log settings are back on."
  fi
  exit 0
fi

if [[ ! -f $CONF ]]; then
  command -v mangohud >/dev/null &&
    echo "MangoHud: no MangoHud.conf yet. Make one (for example with GOverlay), then run setup/mangohud-log.sh to show game frame rates on the System Display."
  exit 0
fi
# MangoHud has one log: leave the user's log settings alone unless asked to switch them off
if unblocked | grep -qE "$OWN"; then
  if [[ ${1:-} != --take-over ]]; then
    echo "MangoHud: you have your own log settings, so the System Display won't show frame rates."
    echo "  To switch yours off and show them: setup/mangohud-log.sh --take-over (undo puts yours back)."
    exit 0
  fi
  awk -v off="$OFF" -v own="$OWN" -v b="$BEGIN" -v e="$END" '
    $0 == b { skip = 1 } !skip && $0 ~ own { $0 = off $0 } { print } skip && $0 == e { skip = 0 }' "$CONF" | rewrite
  echo "MangoHud: your own log settings are switched off (setup/mangohud-log.sh undo puts them back)."
fi
{ unblocked; printf '%s\nautostart_log=1\nlog_interval=1000\noutput_folder=%s\n%s\n' "$BEGIN" "$LOGS" "$END"; } | rewrite
echo "MangoHud: frame-rate log on, for games you start with MangoHud."
