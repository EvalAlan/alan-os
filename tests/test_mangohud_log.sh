#!/bin/bash
# Tests for setup/mangohud-log.sh against a throwaway config folder.
# Run: bash tests/test_mangohud_log.sh   (from anywhere)
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PASS=0; FAIL=0
check() { if [[ $2 == 0 ]]; then PASS=$((PASS+1)); echo "ok   $1"; else FAIL=$((FAIL+1)); echo "FAIL $1: $3"; fi; }
setup_env() {
  T=$(mktemp -d)
  export XDG_CONFIG_HOME=$T/config XDG_STATE_HOME=$T/state XDG_RUNTIME_DIR=$T/run
  CONF=$XDG_CONFIG_HOME/MangoHud/MangoHud.conf
  mkdir -p "$(dirname "$CONF")"
  printf 'fps\nposition=top-left\n' > "$CONF"
  chmod 600 "$CONF"
}
run() { "$ROOT/setup/mangohud-log.sh" "$@" > "$T/out" 2>&1; }

test_adds_block() {
  setup_env; run
  local ok=0 msg=""
  grep -qx 'autostart_log=1' "$CONF" || { ok=1; msg="no autostart_log"; }
  grep -qx 'log_interval=1000' "$CONF" || { ok=1; msg+=" no interval"; }
  grep -qx "output_folder=$T/run/mangohud" "$CONF" || { ok=1; msg+=" wrong folder"; }
  head -2 "$CONF" | grep -qx 'position=top-left' || { ok=1; msg+=" own settings moved"; }
  [[ $(stat -c %a "$CONF") == 600 ]] || { ok=1; msg+=" permissions changed"; }
  check test_adds_block $ok "$msg"; rm -rf "$T"
}

test_twice_adds_once() {
  setup_env; run; run
  local n; n=$(grep -c '^autostart_log=1$' "$CONF")
  check test_twice_adds_once $(( n == 1 ? 0 : 1 )) "found $n blocks"; rm -rf "$T"
}

test_undo_restores_file() {
  setup_env; cp "$CONF" "$T/before"; run; run undo
  cmp -s "$CONF" "$T/before"
  check test_undo_restores_file $? "$(diff "$T/before" "$CONF")"; rm -rf "$T"
}

test_undo_without_block_changes_nothing() {
  setup_env; cp "$CONF" "$T/before"; run undo
  cmp -s "$CONF" "$T/before" && [[ ! -s $T/out ]]
  check test_undo_without_block_changes_nothing $? "$(cat "$T/out")"; rm -rf "$T"
}

test_own_log_settings_left_alone() {
  setup_env; printf 'output_folder=/home/me/logs\n' >> "$CONF"; cp "$CONF" "$T/before"; run
  local ok=0 msg=""
  cmp -s "$CONF" "$T/before" || { ok=1; msg="file changed"; }
  grep -q "your own log settings" "$T/out" || { ok=1; msg+=" no explanation"; }
  check test_own_log_settings_left_alone $ok "$msg"; rm -rf "$T"
}

test_take_over_and_undo() {
  setup_env
  printf 'output_folder=/home/me/logs\nlog_duration=30\nlog_interval=100\ntoggle_logging=Shift_L+F2\n' >> "$CONF"
  cp "$CONF" "$T/before"; run --take-over
  local ok=0 msg=""
  grep -qE '^\s*(output_folder=/home|log_duration|log_interval=100$)' "$CONF" && { ok=1; msg="own settings still on"; }
  grep -qx 'log_interval=1000' "$CONF" || { ok=1; msg+=" no block"; }
  grep -qx 'toggle_logging=Shift_L+F2' "$CONF" || { ok=1; msg+=" toggle key lost"; }
  run   # a later ./install.sh keeps it
  [[ $(grep -c '^autostart_log=1$' "$CONF") == 1 ]] || { ok=1; msg+=" reinstall broke it"; }
  run undo
  cmp -s "$CONF" "$T/before" || { ok=1; msg+=" undo: $(diff "$T/before" "$CONF" | tr '\n' ' ')"; }
  check test_take_over_and_undo $ok "$msg"; rm -rf "$T"
}

test_no_config_creates_nothing() {
  setup_env; rm "$CONF"; run
  [[ ! -e $CONF ]]
  check test_no_config_creates_nothing $? "made a MangoHud.conf"; rm -rf "$T"
}

test_adds_block; test_twice_adds_once; test_undo_restores_file
test_undo_without_block_changes_nothing; test_own_log_settings_left_alone; test_take_over_and_undo
test_no_config_creates_nothing
echo "$PASS passed, $FAIL failed"
((FAIL == 0))
