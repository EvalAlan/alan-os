#!/usr/bin/env python3
"""Install the distribution logo, with KDE and generic launcher fallbacks.

usage: logo.py                 menu, splash and the installed AlanOS icon themes (install.sh)
       logo.py --icons DIR     only the icon themes built under DIR (build.sh: build/icons), so a rebuilt
                               theme already has the logo and WhiteSur's Apple logo never shows through
"""
import base64
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

HOME = Path.home()
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config") / "alanos"
REPO = Path(__file__).resolve().parents[1]
LAUNCHER = REPO / "assets/launcher-fallback.svg"
IMAGE_MAGICK = shutil.which("magick") or shutil.which("convert")
SIZE = 256

ICON_NAMES = (
    "start-here", "start-here-kde", "start-here-kde-plasma", "distributor-logo",
    "start-here-symbolic", "start-here-kde-symbolic", "start-here-kde-plasma-symbolic",
    "distributor-logo-symbolic",
)


def os_release():
    override = os.environ.get("ALANOS_OS_RELEASE")
    paths = [Path(override)] if override else [Path("/etc/os-release"), Path("/usr/lib/os-release")]
    for path in paths:
        if not path.is_file():
            continue
        values = {}
        for line in path.read_text().splitlines():
            key, separator, value = line.partition("=")
            if separator and key in {"ID", "NAME", "LOGO"}:
                try:
                    fields = shlex.split(value, comments=True)
                except ValueError:
                    continue
                if fields:
                    values[key] = " ".join(fields)
        return values
    return {}


def find_icon(name):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+", name):
        return None

    system_roots = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
    roots = [DATA, *(Path(path) for path in system_roots.split(":") if path)]
    for root in roots:
        for ext in ("svg", "png"):
            filename = f"{name}.{ext}"
            for relative in (f"pixmaps/{filename}", f"icons/{filename}"):
                direct = root / relative
                if direct.is_file():
                    return direct

            # Prefer the distro's unthemed artwork over copies in third-party themes.
            icon_root = root / "icons"
            for pattern in (f"hicolor/scalable/*/{filename}", f"hicolor/*/*/{filename}", f"*/*/*/{filename}"):
                for hit in sorted(icon_root.glob(pattern)):
                    theme = hit.relative_to(icon_root).parts[0]
                    if theme.startswith(("AlanOS", "WhiteSur")):
                        continue
                    if hit.is_file():
                        return hit
    return None


def source():
    for ext in ("svg", "png"):
        custom = CONFIG / f"logo.{ext}"
        if custom.is_file():
            return custom, "custom"

    info = os_release()
    distro = info.get("ID", "")
    for name in (info.get("LOGO", ""), f"{distro}-logo" if distro else "", distro):
        icon = find_icon(name)
        if icon:
            return icon, info.get("NAME", "distribution")
    if distro == "cachyos":
        return REPO / "assets/cachyos.svg", "CachyOS"

    kde_logo = find_icon("start-here-kde-plasma")
    return (kde_logo, "KDE Plasma") if kde_logo else (LAUNCHER, "generic launcher")


def magick(*args):
    return subprocess.run([IMAGE_MAGICK, *args], capture_output=True, check=True).stdout


def rasterize(src, dest):
    converter = shutil.which("rsvg-convert") if src.suffix == ".svg" else None
    if converter:
        subprocess.run([converter, "-a", "-w", str(SIZE), "-h", str(SIZE), src, "-o", dest], check=True)
    else:
        magick(src, "-resize", f"{SIZE}x{SIZE}", dest)


def embedded_png(data):
    encoded = base64.b64encode(data).decode()
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        f'width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">'
        f'<image width="{SIZE}" height="{SIZE}" xlink:href="data:image/png;base64,{encoded}"/></svg>\n'
    )


def monochrome(png, colour):
    args = [png]
    # Light lettering on a colored field becomes a cutout in the menu icon.
    opaque = float(magick(png, "-alpha", "extract", "-threshold", "50%", "-format", "%[fx:mean]", "info:"))
    light = float(magick(png, "(", "+clone", "-alpha", "off", "-colorspace", "HSL", "-channel", "B",
                         "-separate", "+channel", "-threshold", "85%", ")", "(", "-clone", "0", "-alpha",
                         "extract", "-threshold", "50%", ")", "-delete", "0", "-compose", "multiply",
                         "-composite", "-format", "%[fx:mean]", "info:"))
    if opaque > 0 and light / opaque < 0.6:
        args += ["-channel", "A", "-fx", "lightness < 0.85 ? a : 0", "+channel"]
    args += ["-fill", colour, "-colorize", "100", "-trim", "+repage"]
    args += ["-gravity", "center", "-background", "none", "-extent", f"{SIZE}x{SIZE}", "png:-"]
    return embedded_png(magick(*args))


def install(src, icon_root=None):
    plasma = DATA / "plasma"
    menu = plasma / "plasmoids/org.alanos.menu/contents/images"

    if src == LAUNCHER:
        svg = LAUNCHER.read_text()
        dark = svg.replace("#1fc9b3", "#f1f5f9")
        light = svg.replace("#1fc9b3", "#1e293b")
    else:
        with TemporaryDirectory() as directory:
            png = Path(directory) / "logo.png"
            rasterize(src, png)
            dark = monochrome(png, "#f1f5f9")
            light = monochrome(png, "#1e293b")
    choices = (
        ("AlanOS", "org.alanos.desktop", "logo-white.svg", dark),
        ("AlanOSLight", "org.alanos.light.desktop", "logo-dark.svg", light),
    )

    for theme, package, filename, svg in choices:
        if icon_root is None:
            splash = plasma / "look-and-feel" / package / "contents/splash/images"
            for target in (menu / filename, splash / filename):
                if target.parent.is_dir():
                    target.write_text(svg)

        icons = (icon_root or DATA / "icons") / theme / "places/scalable"
        if icons.is_dir():
            for name in ICON_NAMES:
                for ext in ("png", "svg"):
                    (icons / f"{name}.{ext}").unlink(missing_ok=True)
                if name.endswith("-symbolic"):
                    (icons / f"{name}.svg").write_text(svg)
                else:
                    shutil.copyfile(src, icons / f"{name}{src.suffix}")


def main():
    icon_root = None
    if sys.argv[1:2] == ["--icons"] and len(sys.argv) == 3:
        icon_root = Path(sys.argv[2])
    elif sys.argv[1:]:
        raise SystemExit(__doc__)
    if not IMAGE_MAGICK:
        raise SystemExit("Alan-OS branding needs ImageMagick (magick or convert).")
    src, name = source()
    try:
        install(src, icon_root)
    except (OSError, subprocess.CalledProcessError) as error:
        if src == LAUNCHER:
            raise
        print(f"Could not render the {name} logo ({error}). Using the generic launcher.")
        install(LAUNCHER, icon_root)
        name = "generic launcher"
    print(f"Logo: {name}.")


if __name__ == "__main__":
    main()
