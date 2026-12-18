#!/bin/bash
# Turn on MangoHud's log so the System Display can show a game's frame rate.
#   setup/mangohud-log.sh          add the log lines to MangoHud.conf (run by ./install.sh)
#   setup/mangohud-log.sh undo     take them out again
# The log goes to $XDG_RUNTIME_DIR/mangohud, which is in RAM and cleared at logout. The System
# Display makes that folder and deletes logs not written for an hour. MangoHud shows a small dot
# in its HUD while it logs.
set -euo pipefail
cd "$(dirname "$0")/.."
source setup/lib.sh
CONF=$ALANOS_CONFIG/MangoHud/MangoHud.conf
BEGIN="# >>> Alan-OS: frame rate for the System Display (setup/mangohud-log.sh) >>>"
END="# <<< Alan-OS: frame rate for the System Display <<<"
LOGS=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/mangohud
# the file without our block
unblocked() { awk -v b="$BEGIN" -v e="$END" '$0 == b { skip = 1; next } skip && $0 == e { skip = 0; next } !skip' "$CONF"; }
# replace the file's contents in place, keeping its permissions
rewrite() { local t; t=$(mktemp); cat > "$t"; cat "$t" > "$CONF"; rm -f "$t"; }

if [[ ${1:-} == undo ]]; then
  if [[ -f $CONF ]] && grep -qxF -- "$BEGIN" "$CONF"; then
    unblocked | rewrite
    echo "MangoHud: frame-rate log turned off."
  fi
  exit 0
fi

if [[ ! -f $CONF ]]; then
  command -v mangohud >/dev/null &&
    echo "MangoHud: no MangoHud.conf yet. Make one (for example with GOverlay), then run setup/mangohud-log.sh to show game frame rates on the System Display."
  exit 0
fi
# MangoHud keeps the last value it reads, so a log setting of yours would be overridden: leave it alone
if unblocked | grep -qE '^\s*(output_folder|autostart_log|log_interval|log_duration)\s*='; then
  echo "MangoHud: you have your own log settings, so the System Display won't show frame rates."
  echo "  To show them, log every second to $LOGS (autostart_log=1, log_interval=1000)."
  exit 0
fi
{ unblocked; printf '%s\nautostart_log=1\nlog_interval=1000\noutput_folder=%s\n%s\n' "$BEGIN" "$LOGS" "$END"; } | rewrite
echo "MangoHud: frame-rate log on, for games you start with MangoHud."
