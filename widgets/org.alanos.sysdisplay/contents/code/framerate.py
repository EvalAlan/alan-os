#!/usr/bin/env python3
"""Keeps the frame rate Alan-OS's KWin script (scripts/alanos_framerate) reports for the focused
window, when that window is full screen or a Steam game, for the System Display to read: one line in $XDG_RUNTIME_DIR/alanos-framerate,
"<unix time> <frames per second> <window title>".

D-Bus starts it on the first report (~/.local/share/dbus-1/services/org.alanos.FrameRate.service,
written by ./install.sh); it exits after a minute without one.
"""
import os
import sys
import time

NAME = "org.alanos.FrameRate"
PATH = "/org/alanos/FrameRate"
IDLE_SECONDS = 60
XML = f"""<node><interface name="{NAME}">
  <method name="Report">
    <arg type="s" name="title" direction="in"/><arg type="s" name="fps" direction="in"/>
    <arg type="s" name="pid" direction="in"/><arg type="s" name="fullscreen" direction="in"/>
  </method>
</interface></node>"""


def line(title, fps, now):
    """The file's line, or None if fps isn't a number."""
    try:
        value = float(fps)
    except ValueError:
        return None
    if value != value or value < 0:
        return None
    title = " ".join(str(title).split())[:80]
    return f"{now:.1f} {value:.1f} {title}\n"


def steam_game(pid, proc="/proc"):
    """Whether Steam launched the process: its games (Proton's too) inherit SteamGameId, and the
    Steam client itself has none."""
    try:
        with open(f"{proc}/{int(pid)}/environ", "rb") as f:
            env = f.read().split(b"\0")
    except (OSError, ValueError):
        return False
    return any(v.split(b"=", 1)[0] in (b"SteamGameId", b"SteamAppId") and v.split(b"=", 1)[1] not in (b"", b"0")
               for v in env if b"=" in v)


def wanted(pid, fullscreen, cache, proc="/proc"):
    """Whether to show this window's rate; the Steam check is kept per process."""
    if fullscreen == "1":
        return True
    if pid not in cache:
        if len(cache) > 64:
            cache.clear()
        cache[pid] = steam_game(pid, proc)
    return cache[pid]


def write(path, text):
    """Replace the file in one step, so a reader never sees half a line."""
    tmp = f"{path}.{os.getpid()}"
    with open(tmp, "w") as f:
        f.write(text)
    os.replace(tmp, path)


def main():
    from gi.repository import Gio, GLib

    out = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}", "alanos-framerate")
    loop = GLib.MainLoop()
    last = [time.monotonic()]
    steam = {}

    def on_call(conn, sender, path, iface, method, params, invocation):
        title, fps, pid, fullscreen = params.unpack()
        text = line(title, fps, time.time()) if wanted(pid, fullscreen, steam) else None
        if text:
            write(out, text)
        last[0] = time.monotonic()
        invocation.return_value(None)

    def on_bus(conn, name):
        conn.register_object(PATH, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], on_call, None, None)

    def idle_check():
        if time.monotonic() - last[0] > IDLE_SECONDS:
            loop.quit()
            return False
        return True

    Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE, on_bus, None, lambda *a: loop.quit())
    GLib.timeout_add_seconds(10, idle_check)
    loop.run()
    return 0


if __name__ == "__main__":
    sys.exit(main())
