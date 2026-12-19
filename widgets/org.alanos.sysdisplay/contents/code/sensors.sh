#!/bin/sh
# Readings ksystemstats doesn't cover, for SystemData.qml, which runs this every 2 s.
# One reading per line, all numbers raw from the kernel:
#   temp <chip> <label> <millidegrees C>    every hwmon temperature (spaces in labels become _)
#   gpu <fan pwm 0-255> <power cap µW> <memory clock MHz>    first AMD GPU; "-" if unknown
#   load <1 min> <5 min> <15 min> <threads>
#   procs <count>
#   mem <available kB> <cached kB>
#   game <name> <log modified, Unix s>, then gamehead <csv header> and gamerow <newest csv row>:
#     the newest MangoHud log, when its logging is on (setup/mangohud-log.sh)
for h in /sys/class/hwmon/hwmon*; do
  chip=$(cat "$h/name" 2>/dev/null) || continue
  for t in "$h"/temp*_input; do
    n=${t##*/}; n=${n%_input}
    # an NVMe drive answers each read with a command, so read only its overall (Composite) value
    [ "$chip" = nvme ] && [ "$n" != temp1 ] && continue
    v=$(cat "$t" 2>/dev/null) || continue
    label=$(cat "$h/${n}_label" 2>/dev/null) || label=$n
    echo "temp $chip $(printf %s "$label" | tr ' ' _) $v"
  done
  if [ "$chip" = amdgpu ] && [ -z "$gpu" ]; then
    gpu=1
    pwm=$(cat "$h/pwm1" 2>/dev/null) || pwm=-
    cap=$(cat "$h/power1_cap" 2>/dev/null) || cap=-
    mclk=$(sed -n 's/^[0-9]*: *\([0-9]*\)[Mm][Hh]z *\*.*/\1/p' "$h/device/pp_dpm_mclk" 2>/dev/null)
    echo "gpu $pwm $cap ${mclk:--}"
  fi
done
read -r l1 l5 l15 tasks _ < /proc/loadavg
echo "load $l1 $l5 $l15 ${tasks#*/}"
set -- /proc/[0-9]*
echo "procs $#"
while read -r k v _; do
  case $k in MemAvailable:) avail=$v ;; Cached:) cached=$v ;; esac
done < /proc/meminfo
echo "mem ${avail:--} ${cached:--}"
# /tmp is shared by every user: only read a real folder of our own
logs=/tmp/alanos-mangohud-$(id -u)
if [ -d "$logs" ] && [ ! -L "$logs" ] && [ -O "$logs" ]; then
  f=
  for c in "$logs"/*.csv; do
    case $c in *_summary.csv) continue ;; esac
    [ -f "$c" ] && { [ -z "$f" ] || [ "$c" -nt "$f" ]; } && f=$c
  done
  if [ -n "$f" ]; then
    n=${f##*/}; n=${n%_????-??-??_??-??-??.csv}
    echo "game $(printf %s "$n" | tr ' ' _) $(stat -c %Y "$f")"
    echo "gamehead $(grep -m1 '^fps,' "$f")"
    echo "gamerow $(tail -n1 "$f")"
  fi
fi
