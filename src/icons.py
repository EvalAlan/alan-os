#!/usr/bin/env python3
"""Alan-OS icon theme: WhiteSur's rounded macOS-style icons, with the folders recoloured from
Apple blue to Alan-OS slate (symbols on folders use the teal accent).

usage: icons.py OUT_DIR THEME_NAME BASE_THEME   (e.g. build/icons/AlanOS "Alan-OS" WhiteSur-dark)
Dolphin gets the slate folder too: WhiteSur draws it as Finder.
Uses Breeze as its parent if WhiteSur isn't installed.
"""
import os
from pathlib import Path
import shutil
import sys

out, name, base = sys.argv[1:4]
accent = os.environ.get("ACCENT_COLOR", "#1fc9b3")
data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
system_dirs = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
roots = [data, *(Path(path) for path in system_dirs if path)]
src = next((root / "icons/WhiteSur/places/scalable" for root in roots
            if (root / "icons/WhiteSur/places/scalable").is_dir()), None)
breeze = "breeze-dark" if "dark" in base else "breeze"
inherits = f"{base},WhiteSur,{breeze},hicolor" if src else f"{breeze},hicolor"

# WhiteSur's folder blues -> slate, darkest to lightest; emblem teal -> Alan-OS accent
COLOURS = {"#46a2d7": "#4a6788", "#60c0f0": "#6786a8", "#83d4fb": "#8fa9c6", "#008ea2": accent}

dst = f"{out}/places/scalable"
os.makedirs(dst, exist_ok=True)
n = 0
for f in sorted(os.listdir(src)) if src else ():
    if not f.endswith(".svg"):
        continue
    path = src / f
    try:
        svg = open(path).read()
    except OSError:
        continue
    if "#46a2d7" not in svg.lower():
        continue
    for a, b in COLOURS.items():
        svg = svg.replace(a, b).replace(a.upper(), b)
    open(f"{dst}/{f}", "w").write(svg)
    n += 1

# WhiteSur's Dolphin icon is the Finder face; give Dolphin the slate folder instead
apps = ""
if os.path.isfile(f"{dst}/folder.svg"):
    os.makedirs(f"{out}/apps/scalable", exist_ok=True)
    shutil.copyfile(f"{dst}/folder.svg", f"{out}/apps/scalable/org.kde.dolphin.svg")
    apps = """
[apps/scalable]
Size=64
Context=Applications
MinSize=16
MaxSize=512
Type=Scalable
"""

open(f"{out}/index.theme", "w").write(f"""[Icon Theme]
Name={name}
Comment=Alan-OS branding and icons
Inherits={inherits}
Directories=places/scalable{",apps/scalable" if apps else ""}

[places/scalable]
Size=64
Context=Places
MinSize=16
MaxSize=512
Type=Scalable
{apps}""")
print(f"{name}: {n} folder icons recoloured" if src else f"{name}: using Breeze icons")
