# Night Light, modes, accent and Quick Look: plan

**Spec:** docs/superpowers/specs/2027-01-01-night-focus-game-design.md. Alan asked for all of it to be built in one go, in session.

**Architecture:** helpers in `setup/modes/`, installed to `~/.local/share/alanos/bin` by `setup/modes.sh` (`undo` removes them).
Widgets and shortcuts only call the helpers. No commits until Alan asks.

- [x] 1. `alanos-nightlight toggle|tick|status|warmth N`; Control Centre tile and warmth row; Super+Ctrl+N
- [x] 2. `alanos-mode game` (D-Bus `org.alanos.GameMode`), told about new windows by KWin script `alanos_gamemode`
- [x] 3. `alanos-mode focus` in `alanos-focus.service`; `alanos-mode restore` at login; logo menu; Super+Ctrl+D
- [x] 4. `alanos-accent on|off|update` with a path unit; logo menu
- [x] 5. `alanos-quicklook FILE`, `QuickLook.qml`, Dolphin service menu and Space
- [x] 6. install.sh, uninstall.sh, README, tests, live check on Venus

**Review focus (each gets a test):** override outlives a reboot past its end; no location, so no sunset time;
monitor unplugged during Focus; a game's launcher closes before the game opens; file names with spaces, quotes, `#` and `%`.
