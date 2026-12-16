#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
helper=$PWD/panels.sh
source lib.sh

config_dir=${XDG_CONFIG_HOME:-$HOME/.config}
applets=plasma-org.kde.plasma.desktop-appletsrc
original=$ALANOS_STATE/panels-original
legacy=$config_dir/$applets.bak-alanos

case ${1:-} in
  --has-backup)
    [[ -s $original/$applets || -s $legacy ]]
    ;;
  --backup)
    [[ ! -s $original/$applets ]] || exit 0
    mkdir -p -m 700 "$ALANOS_STATE"
    pending=$(mktemp -d "$ALANOS_STATE/.panels-original.XXXXXX")
    trap 'rm -rf -- "$pending"' EXIT
    if [[ -s $legacy ]]; then
      cp -- "$legacy" "$pending/$applets"
    else
      cp -- "$config_dir/$applets" "$pending/$applets"
      [[ ! -f $config_dir/plasmashellrc ]] || cp -- "$config_dir/plasmashellrc" "$pending/"
    fi
    mv -T -n -- "$pending" "$original"
    ;;
  --restore)
    "$helper" --has-backup || { echo "No saved Alan-OS panel layout." >&2; exit 1; }
    if [[ ${2:-} != --yes ]]; then
      read -r -p "Restore the original Plasma panels? [y/N] " answer
      [[ $answer == [yY] ]] || exit 0
    fi
    "$helper" --backup
    before=$(mktemp -d "$ALANOS_STATE/panels-before-restore.XXXXXX")
    systemctl --user stop plasma-plasmashell
    trap 'systemctl --user start plasma-plasmashell' EXIT
    cp -- "$config_dir/$applets" "$before/"
    [[ ! -f $config_dir/plasmashellrc ]] || cp -- "$config_dir/plasmashellrc" "$before/"
    if ! python3 -I panel-layout.py "$original" "$config_dir"; then
      cp -- "$before/"* "$config_dir/"
      exit 1
    fi
    echo "Restored original Plasma panels. Previous configuration saved in $before."
    ;;
  *)
    echo "Usage: $0 --backup | --has-backup | --restore [--yes]" >&2
    exit 2
    ;;
esac
