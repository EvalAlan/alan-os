#!/bin/sh
# Readings ksystemstats doesn't cover, for SystemData.qml, which runs this every 2 s.
# One reading per line, all numbers raw from the kernel:
#   temp <chip> <label> <millidegrees C> [<disk>]    every hwmon temperature (spaces in labels
#     become _); a drive's also names its disk (nvme0n1, sda), and a SATA drive's label is ssd or hdd
#   gpu <fan pwm 0-255> <power cap µW> <memory clock MHz>    first AMD GPU; "-" if unknown
#   energy <µJ used so far> <µJ where it starts over> <uptime, s>    the CPU (its first package),
#     once setup/cpu-power.sh lets us read it
#   load <1 min> <5 min> <15 min> <threads>
#   procs <count>
#   mem <available kB> <cached kB>
#   framerate <reported at, Unix s> <frames per second> <window title>
#     the focused full-screen window or Steam game, while KWin's alanos_framerate script counts its frames
for h in /sys/class/hwmon/hwmon*; do
  chip=$(cat "$h/name" 2>/dev/null) || continue
  for t in "$h"/temp*_input; do
    n=${t##*/}; n=${n%_input}
    # an NVMe drive answers each read with a command, so read only its overall (Composite) value
    [ "$chip" = nvme ] && [ "$n" != temp1 ] && continue
    v=$(cat "$t" 2>/dev/null) || continue
    label=$(cat "$h/${n}_label" 2>/dev/null) || label=$n
    disk=
    # a SATA drive (setup/drive-temps.sh): say whether it spins
    if [ "$chip" = drivetemp ]; then
      for r in "$h"/device/block/*/queue/rotational; do
        if [ "$(cat "$r" 2>/dev/null)" = 1 ]; then label=hdd; else label=ssd; fi
        disk=${r%/queue/rotational}; disk=" ${disk##*/}"
      done
    elif [ "$chip" = nvme ]; then
      for b in "$h"/device/nvme*n*; do [ -e "$b" ] && { disk=" ${b##*/}"; break; }; done
    fi
    echo "temp $chip $(printf %s "$label" | tr ' ' _) $v$disk"
  done
  if [ "$chip" = amdgpu ] && [ -z "$gpu" ]; then
    gpu=1
    pwm=$(cat "$h/pwm1" 2>/dev/null) || pwm=-
    cap=$(cat "$h/power1_cap" 2>/dev/null) || cap=-
    mclk=$(sed -n 's/^[0-9]*: *\([0-9]*\)[Mm][Hh]z *\*.*/\1/p' "$h/device/pp_dpm_mclk" 2>/dev/null)
    echo "gpu $pwm $cap ${mclk:--}"
  fi
done
for p in "${ALANOS_POWERCAP:-/sys/class/powercap}"/intel-rapl:?; do
  case $(cat "$p/name" 2>/dev/null) in package-*) ;; *) continue ;; esac
  if e=$(cat "$p/energy_uj" 2>/dev/null) && max=$(cat "$p/max_energy_range_uj" 2>/dev/null) && read -r up _ < /proc/uptime; then
    echo "energy $e $max $up"
  fi
  break
done
read -r l1 l5 l15 tasks _ < /proc/loadavg
echo "load $l1 $l5 $l15 ${tasks#*/}"
set -- /proc/[0-9]*
echo "procs $#"
while read -r k v _; do
  case $k in MemAvailable:) avail=$v ;; Cached:) cached=$v ;; esac
done < /proc/meminfo
echo "mem ${avail:--} ${cached:--}"
# the focused full-screen window's or Steam game's frame rate, counted by KWin (code/framerate.py keeps it)
fr=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/alanos-framerate
if [ -r "$fr" ] && read -r line < "$fr"; then echo "framerate $line"; fi
