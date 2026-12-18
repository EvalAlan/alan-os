# Alan-OS: the parts of your Plasma settings the login screen can use, and nothing private.
# Writes OUT_DIR/kdeglobals (colours, accent, fonts, window title font) and OUT_DIR/kcminputrc
# (cursor) from CONFIG_DIR. Icon themes are left out: the login screen can't read your home.
# Usage: greeter-config.py CONFIG_DIR OUT_DIR
import re
import sys
from pathlib import Path

KEEP = {
    "kdeglobals": {
        re.compile(r"^(Colors|ColorEffects):"): None,  # whole group
        re.compile(r"^General$"): {"ColorScheme", "AccentColor", "font", "fixed", "smallestReadableFont",
                                   "toolBarFont", "menuFont"},
        re.compile(r"^WM$"): None,
    },
    "kcminputrc": {re.compile(r"^Mouse$"): {"cursorTheme", "cursorSize"}},
}


def groups(text):
    name, lines = None, []
    for line in text.splitlines():
        m = re.match(r"^\[(.+)\]\s*$", line)
        if m:
            if name is not None:
                yield name, lines
            name, lines = m.group(1), []
        elif name is not None and "=" in line:
            lines.append(line)
    if name is not None:
        yield name, lines


def filtered(text, rules):
    out = []
    for name, lines in groups(text):
        bare = name.replace("][", "\0").split("\0")[0]
        for pattern, keys in rules.items():
            if pattern.search(bare):
                kept = [l for l in lines if keys is None or l.split("=", 1)[0].strip() in keys]
                if kept:
                    out.append(f"[{name}]\n" + "\n".join(kept) + "\n")
                break
    return "\n".join(out)


def main(src, dst):
    src, dst = Path(src), Path(dst)
    dst.mkdir(parents=True, exist_ok=True)
    for name, rules in KEEP.items():
        f = src / name
        (dst / name).write_text(filtered(f.read_text() if f.exists() else "", rules))
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:3]))
