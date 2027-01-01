#!/usr/bin/env python3
"""Space opens Quick Look in Dolphin, in place of selection mode (still in Dolphin's menu).
  dolphin-space.py FILE apply|undo      FILE: Dolphin's own dolphinui.rc in ~/.local/share/kxmlgui5
A shortcut the user has given either action is left alone. Undo removes only what apply wrote.
"""
import os
import sys
import xml.etree.ElementTree as ET

LOOK, SELECT = "servicemenu_alanos-quicklook.desktop::quicklook", "toggle_selection_mode"
WANTED = {LOOK: "Space", SELECT: ""}


def edit(path, undo=False):
    if os.path.exists(path):
        root = ET.parse(path).getroot()
    elif undo:
        return False
    else:   # version 1 is older than Dolphin's own, so Dolphin takes only the shortcuts from it
        root = ET.Element("gui", name="dolphin", version="1")
    props = root.find("ActionProperties")
    if props is None:
        props = ET.SubElement(root, "ActionProperties", scheme="Default")
    have = {a.get("name"): a for a in props.findall("Action")}
    if undo:
        for name, key in WANTED.items():
            a = have.get(name)
            if a is not None and a.get("shortcut") == key:
                del a.attrib["shortcut"]
                if set(a.attrib) <= {"name"}:
                    props.remove(a)
    else:
        if any(name in have and "shortcut" in have[name].attrib for name in WANTED):
            return False
        for name, key in WANTED.items():
            a = have.get(name)
            if a is None:
                a = ET.SubElement(props, "Action", name=name)
            a.set("shortcut", key)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    text = "<!DOCTYPE gui SYSTEM 'kpartgui.dtd'>\n" + ET.tostring(root, encoding="unicode") + "\n"
    with open(path + ".new", "w") as f:
        f.write(text)
    os.replace(path + ".new", path)
    return True


if __name__ == "__main__":
    edit(sys.argv[1], undo=sys.argv[2:] == ["undo"])
