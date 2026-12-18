# Shared helpers. cfg remembers each setting's value from before Alan-OS first changed it,
# so ./install.sh --uninstall can put it back.
ALANOS_STATE=${XDG_STATE_HOME:-$HOME/.local/state}/alanos
ALANOS_BACKUP=$ALANOS_STATE/config-backup.tsv
ALANOS_CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
ALANOS_DATA=${XDG_DATA_HOME:-$HOME/.local/share}
ALANOS_SETUP=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

alanos_qdbus() { "${ALANOS_QDBUS:-$ALANOS_SETUP/qt-dbus}" "$@"; }  # ALANOS_QDBUS: tests swap in a stub

system_asset() {
  local root roots
  IFS=: read -r -a roots <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for root in "${roots[@]}"; do
    if [[ $root == /* && -e $root/$1 ]]; then
      printf '%s\n' "$root/$1"
      return
    fi
  done
  return 1
}

_groups() { local IFS=/; local g; for g in $1; do printf '%s\0' --group "$g"; done; }

# remember FILE GROUP[/SUBGROUP] KEY   -- note the current value once, before Alan-OS changes it
remember() {
  local f=$1 gp=$2 k=$3 old args=()
  mapfile -d '' args < <(_groups "$gp")
  mkdir -p "$ALANOS_STATE"
  grep -qF -- "$(printf '%s\t%s\t%s\t' "$f" "$gp" "$k")" "$ALANOS_BACKUP" 2>/dev/null && return 0
  old=$(kreadconfig6 --file "$f" "${args[@]}" --key "$k" --default __ALANOS_UNSET__)
  printf '%s\t%s\t%s\t%s\n' "$f" "$gp" "$k" "$(printf %s "$old" | base64 -w0)" >> "$ALANOS_BACKUP"
}

# remembered FILE GROUP KEY  -- print the value from before Alan-OS (empty if it was unset)
remembered() {
  local line
  line=$(grep -F -- "$(printf '%s\t%s\t%s\t' "$1" "$2" "$3")" "$ALANOS_BACKUP" 2>/dev/null | head -1) || return 0
  local v; v=$(printf %s "${line##*$'\t'}" | base64 -d)
  [[ $v == __ALANOS_UNSET__ ]] || printf %s "$v"
}

# cfg FILE GROUP[/SUBGROUP] KEY VALUE
cfg() {
  local args=()
  remember "$1" "$2" "$3"
  mapfile -d '' args < <(_groups "$2")
  kwriteconfig6 --file "$1" "${args[@]}" --key "$3" "$4"
}

# Put every remembered setting back (newest first) and forget the backup.
cfg_restore() {
  [[ -f $ALANOS_BACKUP ]] || return 0
  local f gp k b old args=()
  tac "$ALANOS_BACKUP" | while IFS=$'\t' read -r f gp k b; do
    mapfile -d '' args < <(_groups "$gp")
    old=$(printf %s "$b" | base64 -d)
    if [[ $old == __ALANOS_UNSET__ ]]; then
      kwriteconfig6 --file "$f" "${args[@]}" --key "$k" --delete
    else
      kwriteconfig6 --file "$f" "${args[@]}" --key "$k" "$old"
    fi
  done
  rm -f "$ALANOS_BACKUP"
}
