#!/usr/bin/env python3
"""Pick the logo for the Alan-OS menu and startup splash, in one colour like the Apple logo.

Order: ~/.config/alanos/logo.svg (or .png) > CachyOS (bundled) > your distro's logo (LOGO= in
/etc/os-release) > the KDE Plasma logo. Run by ./install.sh after it copies the widgets and themes.
Needs rsvg-convert and ImageMagick (magick) for anything but the bundled CachyOS logo.
"""
import base64, glob, os, shutil, subprocess, sys, tempfile

HOME = os.path.expanduser("~")
DATA = os.environ.get("XDG_DATA_HOME", f"{HOME}/.local/share")
CFG = os.environ.get("XDG_CONFIG_HOME", f"{HOME}/.config")
LIGHT, DARK = "#f1f5f9", "#1e293b"
SIZE = 256
# where each colour goes
TARGETS = {
    LIGHT: [f"{DATA}/plasma/plasmoids/org.alanos.menu/contents/images/logo-white.svg",
            f"{DATA}/plasma/look-and-feel/org.alanos.desktop/contents/splash/images/logo-white.svg"],
    DARK: [f"{DATA}/plasma/plasmoids/org.alanos.menu/contents/images/logo-dark.svg",
           f"{DATA}/plasma/look-and-feel/org.alanos.light.desktop/contents/splash/images/logo-dark.svg"],
}

def os_release():
    info = {}
    path = os.environ.get("ALANOS_OS_RELEASE", "/etc/os-release")   # override for testing
    for line in open(path) if os.path.exists(path) else []:
        if "=" in line:
            k, v = line.rstrip("\n").split("=", 1)
            info[k] = v.strip('"')
    return info

def find_icon(name):
    if not name:
        return None
    pats = [f"/usr/share/pixmaps/{name}.svg", f"/usr/share/icons/hicolor/scalable/*/{name}.svg",
            f"/usr/share/icons/{name}.svg", f"/usr/share/pixmaps/{name}.png",
            f"/usr/share/icons/hicolor/*/*/{name}.png"]
    for p in pats:
        hits = sorted(glob.glob(p), key=lambda f: os.path.getsize(f), reverse=True)
        if hits:
            return hits[0]
    return None

def source():
    for ext in ("svg", "png"):
        p = f"{CFG}/alanos/logo.{ext}"
        if os.path.exists(p):
            return p, "your logo"
    info = os_release()
    if info.get("ID") == "cachyos":
        return None, "CachyOS"
    name = info.get("LOGO", "")
    for n in (name, f"{name}-logo" if name else "", f"{info.get('ID', '')}-logo", "distributor-logo"):
        p = find_icon(n)
        if p:
            return p, info.get("NAME", "your distro")
    for p in sorted(glob.glob("/usr/share/icons/breeze*/places/*/start-here-kde-plasma.svg"), reverse=True):
        return p, "KDE Plasma"
    return None, "CachyOS (nothing else found)"

def magick(*args, **kw):
    return subprocess.run(["magick", *args], capture_output=True, check=True, **kw).stdout

def mono(src, colour, d):
    png = f"{d}/src.png"
    if src.endswith(".svg"):
        subprocess.run(["rsvg-convert", "-a", "-w", str(SIZE), "-h", str(SIZE), src, "-o", png], check=True)
    else:
        magick(src, "-resize", f"{SIZE}x{SIZE}", png)
    # Logos with light details on a coloured shape (e.g. a white letter in a blue circle) keep those
    # details as see-through cut-outs; all-white logos are used as they are.
    opaque = float(magick(png, "-alpha", "extract", "-threshold", "50%", "-format", "%[fx:mean]", "info:"))
    light = float(magick(png, "(", "+clone", "-alpha", "off", "-colorspace", "HSL", "-channel", "B",
                         "-separate", "+channel", "-threshold", "85%", ")", "(", "-clone", "0", "-alpha",
                         "extract", "-threshold", "50%", ")", "-delete", "0", "-compose", "multiply",
                         "-composite", "-format", "%[fx:mean]", "info:"))
    cut = opaque > 0 and light / opaque < 0.6
    args = [png]
    if cut:
        args += ["-channel", "A", "-fx", "lightness < 0.85 ? a : 0", "+channel"]
    args += ["-fill", colour, "-colorize", "100", "-trim", "+repage", "-gravity", "center",
             "-background", "none", "-extent", f"{SIZE}x{SIZE}", "png:-"]
    data = base64.b64encode(magick(*args)).decode()
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            f'width="{SIZE}" height="{SIZE}" viewBox="0 0 {SIZE} {SIZE}">'
            f'<image width="{SIZE}" height="{SIZE}" xlink:href="data:image/png;base64,{data}"/></svg>\n')

def main():
    src, label = source()
    if src is None:
        print(f"Logo: {label}.")
        return
    if not (shutil.which("magick") and (shutil.which("rsvg-convert") or not src.endswith(".svg"))):
        print(f"Logo: keeping the bundled one (install imagemagick and librsvg to use the {label} logo).")
        return
    with tempfile.TemporaryDirectory() as d:
        for colour, paths in TARGETS.items():
            svg = mono(src, colour, d)
            for p in paths:
                if os.path.isdir(os.path.dirname(p)):
                    open(p, "w").write(svg)
    print(f"Logo: {label} ({src}).")

if __name__ == "__main__":
    sys.exit(main())
