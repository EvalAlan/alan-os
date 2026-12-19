#!/usr/bin/env python3
"""Keeps the frame rate Alan-OS's KWin script (scripts/alanos_framerate) reports for the focused
full-screen window, for the System Display to read: one line in $XDG_RUNTIME_DIR/alanos-framerate,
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
  <method name="Report"><arg type="s" name="title" direction="in"/><arg type="s" name="fps" direction="in"/></method>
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

    def on_call(conn, sender, path, iface, method, params, invocation):
        title, fps = params.unpack()
        text = line(title, fps, time.time())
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
