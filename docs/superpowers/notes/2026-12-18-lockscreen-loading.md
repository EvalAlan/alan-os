# How Alan-OS loads its own lock screen (Task 1 findings)

ROUTE=separate-shell, package id `org.alanos.lockscreen`.

## What was proven (Plasma 6.8.4, Wayland, 2026-12-18)

- A shell package holding only `metadata.json` and `contents/lockscreen/` loads in
  `/usr/lib/kscreenlocker_greet --testing --shell org.alanos.lockscreen` once installed at
  `$XDG_DATA_HOME/plasma/shells/org.alanos.lockscreen/`. Verified by changing the password
  placeholder and seeing it on screen.
- The metadata must carry `"X-Plasma-APIVersion": "2"` and `"KPackageStructure": "Plasma/Shell"`.
  Without the API version the greeter logs "Lockscreen QML outdated, falling back to default"
  and shows the stock lock screen. That fallback is the safety net.
- The real greeter chooses its shell from the `PLASMA_DEFAULT_SHELL` environment variable.
  `plasmashell`, `kcm_screenlocker` and `ksmserver-logout-greeter` read it too, so it must not
  go into the session-wide environment (`environment.d`).
- KWin starts the greeter (`libKScreenLocker`, `KSldApp::setGreeterEnvironment`, seeded from
  KWin's own process environment). `kwin_wayland` itself does not read `PLASMA_DEFAULT_SHELL`.

## Route

A systemd user drop-in sets the variable for KWin only:

```
~/.config/systemd/user/plasma-kwin_wayland.service.d/alanos-lockscreen.conf
[Service]
Environment=PLASMA_DEFAULT_SHELL=org.alanos.lockscreen
```

plasmashell runs in its own unit (`plasma-plasmashell.service`) and is unaffected. This takes
effect at the next login. Restarting KWin to apply it now would end the Wayland session, so don't.

Limits: Wayland sessions only. An X11 session keeps the stock lock screen.

## Undo

Remove the drop-in and the package, then run `systemctl --user daemon-reload`. The stock lock
screen returns at the next login.
