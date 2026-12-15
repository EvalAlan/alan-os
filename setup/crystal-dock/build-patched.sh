#!/bin/bash
# Rebuild Crystal Dock (AUR crystal-dock-git) with the Alan-OS patch that opens the Applications
# menu above the dock instead of over it. Run it yourself; it asks for your password to install.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git clone --depth 1 https://aur.archlinux.org/crystal-dock-git.git "$work/pkg"
cp "$here/menu-above-dock.patch" "$work/pkg/"
cd "$work/pkg"
# apply the patch at the start of prepare() (or add a prepare() if the PKGBUILD has none)
if grep -q '^prepare()' PKGBUILD; then
  sed -i '/^prepare() *{/a\  patch -d "$srcdir/${_pkgname:-crystal-dock}" -p1 < "$srcdir/../menu-above-dock.patch"' PKGBUILD
else
  printf '\nprepare() {\n  patch -d "$srcdir/crystal-dock" -p1 < "$srcdir/../menu-above-dock.patch"\n}\n' >> PKGBUILD
fi
grep -n -A3 '^prepare' PKGBUILD
read -rp "Build and install patched Crystal Dock? [y/N] " a
[[ $a == [yY]* ]] || exit 0
makepkg -si
echo "Done. Quit and reopen Crystal Dock to use it."
