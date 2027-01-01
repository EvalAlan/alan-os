#!/bin/bash
# Alan-OS: CPU power for the System Display. The kernel lets only root read the CPU's energy counter,
# because fine-grained power readings can leak what programs are doing. This lets administrators
# (the wheel or sudo group) read it too, now and at boot; other accounts still can't.
#   setup/cpu-power.sh        allow it (asks for your password)
#   setup/cpu-power.sh undo   only root again
set -euo pipefail
RULE=${ALANOS_CPU_POWER_RULE:-/etc/udev/rules.d/49-alanos-cpu-power.rules}
POWERCAP=${ALANOS_POWERCAP:-/sys/class/powercap}

counters() {      # the whole-CPU counters, not the per-part ones inside them
  local d
  for d in "$POWERCAP"/intel-rapl:?; do
    [[ $(cat "$d/name" 2>/dev/null) == package-* ]] && echo "$d/energy_uj"
  done
  return 0
}
mapfile -t files < <(counters)

case ${1:-} in
  undo)
    if [[ -e $RULE ]]; then
      sudo rm -f "$RULE"
      sudo udevadm control --reload
      for f in "${files[@]}"; do sudo chown root:root "$f"; sudo chmod 400 "$f"; done
      echo "Only root can read the CPU's power use again."
    fi ;;
  "")
    ((${#files[@]})) || { echo "This CPU doesn't report its power use to Linux; nothing changed." >&2; exit 1; }
    group=
    for g in wheel sudo; do
      [[ " $(id -nG) " == *" $g "* ]] && { group=$g; break; }
    done
    [[ $group ]] || { echo "Your account isn't an administrator (wheel or sudo group); nothing changed." >&2; exit 1; }
    sudo tee "$RULE" > /dev/null <<EOF
# Alan-OS (setup/cpu-power.sh): administrators may read the CPU's energy counter
ACTION=="add|change", SUBSYSTEM=="powercap", KERNEL=="intel-rapl:?", ATTR{name}=="package-*", RUN+="/usr/bin/chgrp $group /sys%p/energy_uj", RUN+="/usr/bin/chmod 440 /sys%p/energy_uj"
EOF
    sudo udevadm control --reload
    sudo udevadm trigger --action=change --subsystem-match=powercap --settle
    [[ -r ${files[0]} ]] || { echo "The rule is in place, but the counter still can't be read. Try again after a restart." >&2; exit 1; }
    echo "The System Display can now show the CPU's power use." ;;
  *) echo "usage: setup/cpu-power.sh [undo]" >&2; exit 2 ;;
esac
