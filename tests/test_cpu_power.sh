#!/bin/bash
# Tests for setup/cpu-power.sh and the energy line of sensors.sh, with a fake counter folder and
# stubbed sudo and id (nothing on the real system is touched). Run: bash tests/test_cpu_power.sh
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PASS=0; FAIL=0
check() { if [[ $2 == 0 ]]; then PASS=$((PASS+1)); echo "ok   $1"; else FAIL=$((FAIL+1)); echo "FAIL $1: $3"; fi; }
setup_env() {
  T=$(mktemp -d); mkdir -p "$T/bin" "$T/cap/intel-rapl:0" "$T/cap/intel-rapl:0:0" "$T/cap/intel-rapl:1"
  export ALANOS_POWERCAP=$T/cap ALANOS_CPU_POWER_RULE=$T/rule CALLS=$T/calls GROUPS_STUB="me wheel"
  echo psys > "$T/cap/intel-rapl:1/name"; echo core > "$T/cap/intel-rapl:0:0/name"
  echo package-0 > "$T/cap/intel-rapl:0/name"
  echo 5000 > "$T/cap/intel-rapl:0/energy_uj"; echo 65532610987 > "$T/cap/intel-rapl:0/max_energy_range_uj"
  : > "$CALLS"
  printf '#!/bin/bash\necho "$@" >> "$CALLS"\ncase $1 in tee|rm) exec "$@" ;; esac\n' > "$T/bin/sudo"
  printf '#!/bin/bash\necho "$GROUPS_STUB"\n' > "$T/bin/id"
  chmod +x "$T/bin/"*
}
run() { PATH=$T/bin:$PATH "$ROOT/setup/cpu-power.sh" "$@" > "$T/out" 2>&1; }

setup_env; run; rc=$?
[[ $rc == 0 ]] && grep -q 'chgrp wheel /sys%p/energy_uj' "$T/rule" && grep -q 'chmod 440' "$T/rule" && grep -q 'udevadm trigger' "$CALLS"
check allows_the_admin_group $? "rc=$rc $(cat "$T/out")"
run undo; [[ ! -e $T/rule ]] && grep -q "chmod 400 $T/cap/intel-rapl:0/energy_uj" "$CALLS"
check undo_gives_it_back_to_root $? "$(cat "$CALLS")"
: > "$CALLS"; run undo; [[ ! -s $CALLS ]]; check undo_twice_does_nothing $? "$(cat "$CALLS")"
GROUPS_STUB="me users" run; rc=$?; [[ $rc == 1 && ! -s $CALLS ]]; check needs_an_administrator $? "rc=$rc"
run --bad; rc=$?; [[ $rc == 2 && ! -s $CALLS ]]; check unknown_option $? "rc=$rc"
grep -qE '^energy 5000 65532610987 [0-9.]+$' <(sh "$ROOT/widgets/org.alanos.sysdisplay/contents/code/sensors.sh")
check sensors_reads_the_whole_cpu $? "no energy line"
rm "$T/cap/intel-rapl:0/energy_uj"
! sh "$ROOT/widgets/org.alanos.sysdisplay/contents/code/sensors.sh" 2>&1 | grep -qE '^energy|cannot|denied'
check sensors_silent_without_access $? "printed something"
rm -rf "$T/cap/"*; run; rc=$?; [[ $rc == 1 && ! -s $CALLS ]]; check cpu_without_a_counter $? "rc=$rc"
rm -rf "$T"
echo "$PASS passed, $FAIL failed"
((FAIL == 0))
