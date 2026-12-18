#!/bin/bash
# Tests for setup/login.sh with stubbed systemctl, sudo and pacman.
# Run: bash tests/test_login.sh   (from anywhere)
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PASS=0; FAIL=0

setup_env() {
  T=$(mktemp -d)
  export XDG_STATE_HOME=$T/state XDG_CONFIG_HOME=$T/config PLM_HOME=$T/plmhome ALANOS_FONT_DIR=$T/fonts XDG_DATA_HOME=$T/data ALANOS_LIBEXEC=$T/libexec ALANOS_POLKIT_DIR=$T/polkit
  mkdir -p "$T/bin" "$XDG_CONFIG_HOME" "$PLM_HOME"
  export CALLS=$T/calls.log STUB_DM=cosmic-greeter.service STUB_UNITS="cosmic-greeter.service plasmalogin.service"
  : > "$CALLS"
  cat > "$T/bin/systemctl" <<'EOF'
#!/bin/bash
echo "systemctl $*" >> "$CALLS"
case "$1" in
  show) echo "$STUB_DM" ;;
  list-unit-files) for u in $STUB_UNITS; do [[ $u == "${@: -1}" ]] && echo "$u disabled"; done ;;
esac
exit 0
EOF
  cat > "$T/bin/sudo" <<'EOF'
#!/bin/bash
echo "sudo $*" >> "$CALLS"
[[ $1 == chown ]] && exit 0
[[ $1 == */alanos-login-wallpaper ]] && exit 0  # never touch the real /etc/plasmalogin.conf
if [[ $1 == install ]]; then  # tests run unprivileged: drop owner/group flags
  a=(); skip=0; for x in "$@"; do ((skip)) && { skip=0; continue; }; [[ $x == -o || $x == -g ]] && { skip=1; continue; }; a+=("$x"); done
  exec "${a[@]}"
fi
exec "$@"
EOF
  chmod +x "$T/bin/"*
  export PATH=$T/bin:$PATH
}
teardown_env() { rm -rf "$T"; }

check() {  # name condition-description, evaluated by caller via return code
  if [[ $2 == 0 ]]; then PASS=$((PASS+1)); echo "ok   $1"; else FAIL=$((FAIL+1)); echo "FAIL $1: $3"; fi
}

state_file() { echo "$XDG_STATE_HOME/alanos/login-dm"; }

test_records_original_dm() {
  setup_env
  "$ROOT/setup/login.sh" --yes > "$T/out" 2>&1
  local ok=0 msg=""
  [[ $(cat "$(state_file)" 2>/dev/null) == cosmic-greeter.service ]] || { ok=1; msg="state: $(cat "$(state_file)" 2>/dev/null)"; }
  local d e; d=$(grep -n "disable cosmic-greeter.service" "$CALLS" | head -1 | cut -d: -f1)
  e=$(grep -n "enable plasmalogin.service" "$CALLS" | head -1 | cut -d: -f1)
  [[ -n $d && -n $e && $d -lt $e ]] || { ok=1; msg+=" order d=$d e=$e"; }
  grep -qE "systemctl (stop|restart|isolate)" "$CALLS" && { ok=1; msg+=" stopped something"; }
  check test_records_original_dm $ok "$msg"
  teardown_env
}

test_state_not_overwritten() {
  setup_env
  "$ROOT/setup/login.sh" --yes > /dev/null 2>&1
  STUB_DM=plasmalogin.service "$ROOT/setup/login.sh" --yes > /dev/null 2>&1
  [[ $(cat "$(state_file)") == cosmic-greeter.service ]]
  check test_state_not_overwritten $? "state is $(cat "$(state_file)")"
  teardown_env
}

test_no_plm_non_arch() {
  setup_env
  STUB_UNITS="cosmic-greeter.service" PATH=$T/bin:/usr/local/nonexistent:/usr/bin "$ROOT/setup/login.sh" --yes --no-pacman > "$T/out" 2>&1
  local rc=$? ok=0 msg=""
  [[ $rc == 0 ]] || { ok=1; msg="rc=$rc"; }
  grep -q plasma-login-manager "$T/out" || { ok=1; msg+=" no hint"; }
  grep -q "enable" "$CALLS" && { ok=1; msg+=" enabled something"; }
  check test_no_plm_non_arch $ok "$msg"
  teardown_env
}

test_undo_restores() {
  setup_env
  "$ROOT/setup/login.sh" --yes > /dev/null 2>&1
  : > "$CALLS"
  "$ROOT/setup/login.sh" undo --yes > "$T/out" 2>&1
  local ok=0 msg=""
  grep -q "enable cosmic-greeter.service" "$CALLS" || { ok=1; msg="no enable"; }
  grep -q "disable plasmalogin.service" "$CALLS" || { ok=1; msg+=" no disable"; }
  [[ ! -e $(state_file) ]] || { ok=1; msg+=" state left"; }
  check test_undo_restores $ok "$msg"
  teardown_env
}

test_undo_missing_dm() {
  setup_env
  "$ROOT/setup/login.sh" --yes > /dev/null 2>&1
  : > "$CALLS"
  STUB_UNITS="plasmalogin.service" "$ROOT/setup/login.sh" undo --yes > "$T/out" 2>&1
  local rc=$? ok=0 msg=""
  [[ $rc == 1 ]] || { ok=1; msg="rc=$rc"; }
  grep -q "Ctrl+Alt+F3" "$T/out" || { ok=1; msg+=" no tty hint"; }
  grep -q "sudo systemctl enable --force" "$T/out" || { ok=1; msg+=" no force hint"; }
  grep -q "disable plasmalogin.service" "$CALLS" && { ok=1; msg+=" disabled plm anyway"; }
  check test_undo_missing_dm $ok "$msg"
  teardown_env
}

test_dry_run_changes_nothing() {
  setup_env
  "$ROOT/setup/login.sh" --dry-run > "$T/out" 2>&1
  local ok=0 msg=""
  grep -E "^sudo|systemctl (enable|disable)" "$CALLS" && { ok=1; msg="changed: $(grep -E '^sudo|enable|disable' "$CALLS" | head -2)"; }
  [[ ! -e $(state_file) ]] || { ok=1; msg+=" wrote state"; }
  grep -q "would run" "$T/out" || { ok=1; msg+=" no preview"; }
  check test_dry_run_changes_nothing $ok "$msg"
  teardown_env
}

test_greeter_settings_written() {
  setup_env
  printf '[Colors:View]\nBackgroundNormal=21,28,38\n\n[General]\nColorScheme=AlanOS\nAccentColor=31,201,179\nfont=Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1\n\n[Icons]\nTheme=AlanOS\n\n[KFileDialog Settings]\nRecent Files=/home/someone/secret.txt\n' > "$XDG_CONFIG_HOME/kdeglobals"
  printf '[Mouse]\ncursorTheme=WhiteSur-cursors\n' > "$XDG_CONFIG_HOME/kcminputrc"
  "$ROOT/setup/login.sh" --yes > /dev/null 2>&1
  local ok=0 msg="" g=$PLM_HOME/.config/kdeglobals
  grep -q "^ColorScheme=AlanOS$" "$g" 2>/dev/null || { ok=1; msg="no scheme"; }
  grep -q "^BackgroundNormal=21,28,38$" "$g" 2>/dev/null || { ok=1; msg+=" no colours"; }
  grep -q "^font=Inter," "$g" 2>/dev/null || { ok=1; msg+=" no font"; }
  grep -qE "Icons|KFileDialog|secret" "$g" 2>/dev/null && { ok=1; msg+=" copied private/unusable groups"; }
  grep -q "^cursorTheme=WhiteSur-cursors$" "$PLM_HOME/.config/kcminputrc" 2>/dev/null || { ok=1; msg+=" no cursor"; }
  grep -q "chown -R plasmalogin:plasmalogin $PLM_HOME/.config" "$CALLS" || { ok=1; msg+=" not chowned"; }
  check test_greeter_settings_written $ok "$msg"
  teardown_env
}

test_wallpaper_helper_installed_and_removed() {
  setup_env
  "$ROOT/setup/login.sh" --yes > /dev/null 2>&1
  local ok=0 msg="" rule=$ALANOS_POLKIT_DIR/49-alanos-login-wallpaper.rules
  [[ -x $ALANOS_LIBEXEC/alanos-login-wallpaper ]] || { ok=1; msg="no helper"; }
  grep -q "subject.user == \"$(id -un)\"" "$rule" 2>/dev/null || { ok=1; msg+=" rule not for this user"; }
  grep -q "$ALANOS_LIBEXEC/alanos-login-wallpaper" "$rule" 2>/dev/null || { ok=1; msg+=" rule not for helper"; }
  grep -q "@USER@\|@HELPER@" "$rule" 2>/dev/null && { ok=1; msg+=" placeholders left"; }
  "$ROOT/setup/login.sh" undo --yes > /dev/null 2>&1
  [[ -e $ALANOS_LIBEXEC/alanos-login-wallpaper || -e $rule ]] && { ok=1; msg+=" not removed on undo"; }
  check test_wallpaper_helper_installed_and_removed $ok "$msg"
  teardown_env
}

test_records_original_dm
test_wallpaper_helper_installed_and_removed
test_state_not_overwritten
test_no_plm_non_arch
test_undo_restores
test_undo_missing_dm
test_dry_run_changes_nothing
test_greeter_settings_written
echo "$PASS passed, $FAIL failed"
[[ $FAIL == 0 ]]
