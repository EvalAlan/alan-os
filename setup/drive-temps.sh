#!/bin/bash
# Alan-OS: SATA drive temperatures for the System Display. NVMe drives report theirs on their own;
# SATA SSDs and hard drives need the kernel's drivetemp module, which this loads now and at boot.
#   setup/drive-temps.sh        load it (asks for your password)
#   setup/drive-temps.sh undo   stop loading it at boot
set -euo pipefail
CONF=/etc/modules-load.d/alanos-drivetemp.conf
case ${1:-} in
  undo)
    if [ -e "$CONF" ]; then sudo rm -f "$CONF"; echo "drivetemp no longer loads at boot."; fi ;;
  "")
    echo drivetemp | sudo tee "$CONF" > /dev/null
    sudo modprobe drivetemp
    n=$(grep -lx drivetemp /sys/class/hwmon/hwmon*/name 2>/dev/null | wc -l)
    echo "drivetemp loaded: $n SATA drive(s) now report a temperature." ;;
  *) echo "usage: setup/drive-temps.sh [undo]" >&2; exit 2 ;;
esac
