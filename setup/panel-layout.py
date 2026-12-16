"""Restore Plasma panel groups from a stopped shell's configuration snapshot."""
import re
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile

PANEL = re.compile(r"^\[Containments\]\[(\d+)\]$")
PANEL_GROUP = re.compile(r"^\[Containments\]\[(\d+)\]")
VIEW = re.compile(r"^\[PlasmaViews\]\[Panel (\d+)\]")


def groups(path):
    content = path.read_text() if path.exists() else ""
    return re.split(r"(?=^\[)", content, flags=re.MULTILINE)


def group_id(section, pattern):
    match = pattern.match(section.split("\n", 1)[0])
    return match[1] if match else None


def panel_ids(sections):
    return {group_id(section, PANEL) for section in sections
            if group_id(section, PANEL) and "plugin=org.kde.panel" in section.splitlines()}


def merge(current, backup, pattern, current_ids, saved_ids):
    return "".join(section for section in current if group_id(section, pattern) not in current_ids) + "".join(
        section for section in backup if group_id(section, pattern) in saved_ids
    )


def write(path, content):
    with NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as temp:
        temporary = Path(temp.name)
        temp.write(content)
    try:
        temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def main(snapshot, destination):
    applets = "plasma-org.kde.plasma.desktop-appletsrc"
    views = "plasmashellrc"
    current = groups(destination / applets)
    saved = groups(snapshot / applets)
    current_ids, saved_ids = panel_ids(current), panel_ids(saved)
    if any(group_id(section, PANEL) in saved_ids - current_ids for section in current):
        raise ValueError("A saved panel ID now belongs to a desktop containment")
    applets_content = merge(current, saved, PANEL_GROUP, current_ids, saved_ids)

    if (snapshot / views).is_file():
        views_content = merge(groups(destination / views), groups(snapshot / views), VIEW, current_ids, saved_ids)
        write(destination / views, views_content)
    write(destination / applets, applets_content)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
