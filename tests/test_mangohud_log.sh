#!/bin/bash
# Tests for setup/mangohud-log.sh undo, which takes out the MangoHud log earlier Alan-OS versions
# turned on, against a throwaway config folder. Run: bash tests/test_mangohud_log.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PASS=0; FAIL=0
check() { if [[ $2 == 0 ]]; then PASS=$((PASS+1)); echo "ok   $1"; else FAIL=$((FAIL+1)); echo "FAIL $1: $3"; fi; }
OFF="# off for the System Display (setup/mangohud-log.sh): "
BLOCK="# >>> Alan-OS: frame rate for the System Display (setup/mangohud-log.sh) >>>
autostart_log=1
log_interval=1000
output_folder=/tmp/alanos-mangohud-1000
# <<< Alan-OS: frame rate for the System Display <<<"
setup_env() {
  T=$(mktemp -d)
  export XDG_CONFIG_HOME=$T/config XDG_STATE_HOME=$T/state
  CONF=$XDG_CONFIG_HOME/MangoHud/MangoHud.conf
  mkdir -p "$(dirname "$CONF")"
  printf 'fps\noutput_folder=/home/me/logs\nlog_duration=30\ntoggle_logging=Shift_L+F2\n' > "$T/before"
}
run() { "$ROOT/setup/mangohud-log.sh" "$@" > "$T/out" 2>&1; }

test_removes_block() {
  setup_env; { cat "$T/before"; echo "$BLOCK"; } > "$CONF"; chmod 600 "$CONF"; run undo
  local ok=0 msg=""
  cmp -s "$CONF" "$T/before" || { ok=1; msg="$(diff "$T/before" "$CONF" | tr '\n' ' ')"; }
  [[ $(stat -c %a "$CONF") == 600 ]] || { ok=1; msg+=" permissions changed"; }
  check test_removes_block $ok "$msg"; rm -rf "$T"
}

test_switches_own_settings_back_on() {
  setup_env
  { echo fps; echo "${OFF}output_folder=/home/me/logs"; echo "${OFF}log_duration=30"; echo toggle_logging=Shift_L+F2; echo "$BLOCK"; } > "$CONF"
  run undo
  cmp -s "$CONF" "$T/before"
  check test_switches_own_settings_back_on $? "$(diff "$T/before" "$CONF" | tr '\n' ' ')"; rm -rf "$T"
}

test_nothing_to_undo_changes_nothing() {
  setup_env; cp "$T/before" "$CONF"; run undo
  cmp -s "$CONF" "$T/before" && [[ ! -s $T/out ]]
  check test_nothing_to_undo_changes_nothing $? "$(cat "$T/out")"; rm -rf "$T"
}

test_no_config_is_fine() {
  setup_env; run undo
  local rc=$?
  [[ $rc == 0 && ! -e $CONF ]]
  check test_no_config_is_fine $? "rc=$rc"; rm -rf "$T"
}

test_only_undo() {
  setup_env; cp "$T/before" "$CONF"; run
  local rc=$?
  [[ $rc == 2 ]] && cmp -s "$CONF" "$T/before"
  check test_only_undo $? "rc=$rc"; rm -rf "$T"
}

test_removes_block; test_switches_own_settings_back_on; test_nothing_to_undo_changes_nothing
test_no_config_is_fine; test_only_undo
echo "$PASS passed, $FAIL failed"
((FAIL == 0))
