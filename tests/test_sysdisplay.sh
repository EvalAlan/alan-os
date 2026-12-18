#!/bin/bash
# Tests for setup/sysdisplay.sh with a stubbed qt-dbus (no real Plasma calls).
# Run: bash tests/test_sysdisplay.sh   (from anywhere)
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PASS=0; FAIL=0

setup_env() {
  T=$(mktemp -d)
  export CALLS=$T/calls.log STUB_OUT=""
  : > "$CALLS"
  cat > "$T/qt-dbus" <<'STUB'
#!/bin/bash
printf '%s\n---\n' "${@: -1}" >> "$CALLS"
printf '%s' "$STUB_OUT"
STUB
  chmod +x "$T/qt-dbus"
  export ALANOS_QDBUS=$T/qt-dbus
}
teardown_env() { rm -rf "$T"; }
check() { if [[ $2 == 0 ]]; then PASS=$((PASS+1)); echo "ok   $1"; else FAIL=$((FAIL+1)); echo "FAIL $1: $3"; fi; }

test_dry_run_sends_nothing() {
  setup_env
  "$ROOT/setup/sysdisplay.sh" --dry-run > "$T/out" 2>&1
  local rc=$? ok=0 msg=""
  [[ $rc == 0 ]] || { ok=1; msg="rc=$rc"; }
  [[ -s $CALLS ]] && { ok=1; msg+=" called plasma"; }
  grep -q "addWidget" "$T/out" || { ok=1; msg+=" script not shown"; }
  check test_dry_run_sends_nothing $ok "$msg"
  teardown_env
}

test_add_targets_rightmost_full_size() {
  setup_env
  STUB_OUT="Added to the right monitor." "$ROOT/setup/sysdisplay.sh" > "$T/out" 2>&1
  local ok=0 msg=""
  grep -q 'addWidget("org.alanos.sysdisplay", 0, 0, g.width, g.height)' "$CALLS" || { ok=1; msg="no full-size addWidget"; }
  grep -q 'screenGeometry(d.screen).x' "$CALLS" || { ok=1; msg+=" not picking by x"; }
  grep -q "Added to the right monitor." "$T/out" || { ok=1; msg+=" plasma's answer not shown"; }
  check test_add_targets_rightmost_full_size $ok "$msg"
  teardown_env
}

test_add_skips_one_screen_and_duplicates() {
  setup_env
  "$ROOT/setup/sysdisplay.sh" > /dev/null 2>&1
  local ok=0 msg=""
  grep -q 'screenCount < 2' "$CALLS" || { ok=1; msg="no connected-screens check"; }
  grep -q 'widgets("org.alanos.sysdisplay").length' "$CALLS" || { ok=1; msg+=" no duplicate check"; }
  check test_add_skips_one_screen_and_duplicates $ok "$msg"
  teardown_env
}

test_undo_removes_from_all_desktops() {
  setup_env
  "$ROOT/setup/sysdisplay.sh" undo > /dev/null 2>&1
  local ok=0 msg=""
  grep -q 'desktops().forEach' "$CALLS" || { ok=1; msg="not every desktop"; }
  grep -q 'remove()' "$CALLS" || { ok=1; msg+=" no remove"; }
  grep -q 'addWidget' "$CALLS" && { ok=1; msg+=" added on undo"; }
  check test_undo_removes_from_all_desktops $ok "$msg"
  teardown_env
}

test_unknown_option() {
  setup_env
  "$ROOT/setup/sysdisplay.sh" --bogus > /dev/null 2>&1
  local rc=$? ok=0
  [[ $rc == 2 && ! -s $CALLS ]] || ok=1
  check test_unknown_option $ok "rc=$rc"
  teardown_env
}

test_uninstall_removes_display_before_panel_restore() {
  # the panel restore restarts plasmashell; talking to it right after can fail mid-uninstall
  local u="$ROOT/setup/uninstall.sh" ok=0 rm rs
  rm=$(grep -n 'widgets("org.alanos.sysdisplay").forEach' "$u" | head -1 | cut -d: -f1)
  rs=$(grep -n 'panels.sh --restore' "$u" | head -1 | cut -d: -f1)
  [[ -n $rm && -n $rs && $rm -lt $rs ]] || ok=1
  check test_uninstall_removes_display_before_panel_restore $ok "removal line $rm, restore line $rs"
}

test_dry_run_sends_nothing
test_uninstall_removes_display_before_panel_restore
test_add_targets_rightmost_full_size
test_add_skips_one_screen_and_duplicates
test_undo_removes_from_all_desktops
test_unknown_option
echo "$PASS passed, $FAIL failed"
((FAIL == 0))
