# Alan-OS lock screen and login — design

Date: 2026-12-18. Approved by Alan in conversation.

## Intent

The lock screen and the login screen are the last everyday screens that don't look like Alan-OS.
The lock screen is stock Plasma 6.8. Venus logs in through COSMIC's greeter (cosmic-greeter on
greetd). Bring both into the Alan-OS look so that unlocking or booting feels like the same desktop.

Alan is the only person who uses the login screen on Venus and rarely uses COSMIC sessions.

## Goals

- Lock screen in the Alan-OS look: a large thin clock and the date at the top centre, avatar and
  name, a rounded slate glass card behind the password field, a teal focus/accent on the field,
  and media controls in matching glass. The background is the current wallpaper span tile with a
  light blur. Works in both the dark and light variants (taken from the palette files).
- Login through Plasma Login Manager (PLM) using the Alan-OS colour scheme, accent, fonts and
  cursor, with the current span tile as its wallpaper.
- Both are reversible: `./install.sh --uninstall` and a dedicated undo restore the stock lock
  screen and cosmic-greeter.

## Non-goals

- A custom login layout. PLM 6.8.4 compiles its greeter QML into `/usr/lib/plasma-login-greeter`
  and has no theme packages, so the login keeps KDE's layout and only takes colours, fonts,
  cursor and wallpaper. Revisit if KDE adds theme support.
- SDDM themes, a COSMIC greeter restyle, and multi-user login polish.

## Anti-goals (failure even if it "works")

- Any chance of being unable to unlock or log in. Plasma's locker falls back to a built-in
  locker if the lockscreen QML fails to load ("Failed to load lockscreen QML, falling back to
  built-in locker"). The design must keep that safety net and never ship QML that loads but
  hides the password field.
- Shadowing the whole Plasma shell package in `~/.local/share` just to change the lock screen,
  so that a Plasma update leaves the desktop shell itself stale.
- Silently changing the display manager. Every system-level step asks first.
- A broad privilege grant to keep the login wallpaper in step.

## Constraints and findings

- Plasma 6.8 keeps the lock screen in the shell package:
  `/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/` (LockScreen.qml,
  LockScreenUi.qml 536 lines, MainBlock.qml, MediaControls.qml, config.qml/xml, qmldir…).
  `kscreenlocker_greet` loads it through the shell package (`ShellPackage`, `lockscreenmainscript`)
  and has a testing mode with a `--shell` option. It rejects outdated QML ("Lockscreen QML
  outdated, falling back to default").
- `wallpaper-span` (in `~/.local/bin`, outside this repo) already points the lock screen
  wallpaper (`kscreenlockerrc` `[Greeter][Wallpaper]`) at the middle tile on each rotation.
- PLM: `plasmalogin.service`, config in `/etc/plasmalogin.conf`, greeter home and state in
  `/var/lib/plasmalogin` (user `plasmalogin`). The System Settings module syncs Plasma settings
  into the greeter ("synchronizeSettings") and stores the wallpaper under the greeter's
  `wallpapers/` through a KAuth helper (`kcmplasmalogin_authhelper`).
- Generated parts are built from installed system files by `build.sh` so they follow Plasma
  updates. Settings Alan-OS changes are recorded first (`remember` in `setup/lib.sh`) so the
  uninstaller can put them back.
- The repo is public and portable. Login switching must also make sense on other Plasma distros,
  or skip cleanly when PLM isn't available.

## Approaches considered

1. **PLM with Alan-OS settings plus a patched lock screen (chosen).** Login and lock share
   colours, fonts and wallpaper. The lock screen gets the full glass treatment.
2. Keep cosmic-greeter and recolour it through COSMIC's theme. Less risk, but it still looks
   like COSMIC. Rejected by Alan.
3. Lock screen only. Leaves login untouched. Rejected by Alan.

## Design

### 1. Lock screen (user level, no sudo)

- `build.sh` copies the installed `lockscreen/` directory into `build/lockscreen/` and applies
  Alan-OS changes with a Python patcher (`src/lockscreen.py`), using colours and sizes from the
  palette. The changes are anchored text edits with an asserted match count, like the other `src/`
  generators. If any anchor is missing (Plasma changed the QML), the build prints a warning and
  skips the lock screen, and the installer leaves the stock lock screen in place.
- **How the patched QML gets loaded is the first thing to verify.** Do not copy the whole
  shell package into `~/.local/share/plasma/shells/org.kde.plasma.desktop`. In order of
  preference:
  a. a small separate shell package (for example `org.alanos.lockscreen`) containing only the
     lockscreen and a fallback to the stock shell, if the locker can be pointed at it without
     changing plasmashell's own shell;
  b. a user-local shell package holding only `contents/lockscreen` and metadata, if KPackage
     falls back to the system package for every other file;
  c. otherwise, stop and report back to Alan before choosing anything else.
  Verify with `kscreenlocker_greet --testing` (and `--shell` if (a)) before locking for real.
- Visual target (dark; light swaps the palette values):
  ```
            Thursday, 18 December
                  10:42              ← big thin clock, top centre
               ( avatar )
                 Alan
         ╭───────────────────────╮
         │  ••••••••        ➜    │  ← slate glass card, teal focus ring
         ╰───────────────────────╯
      [ ♪ media glass, if playing ]
   (blurred span tile behind everything)
  ```
- Undo: remove the installed lockscreen package or override and reset any key that was changed
  to its remembered value. This is wired into `setup/uninstall.sh`.

### 2. Login (`setup/login.sh`, asks before sudo)

- `setup/login.sh` (also offered by `./install.sh` as an optional extra, like Crystal Dock):
  1. Check that `plasma-login-manager` is available. On Arch-based systems, offer
     `sudo pacman -S plasma-login-manager`. Elsewhere, print what to install and exit cleanly.
  2. Record which display manager is enabled now (`display-manager.service` target) in
     `$ALANOS_STATE`.
  3. Write the Alan-OS settings for the greeter: colour scheme, accent, font, cursor and icons.
     Prefer the same path the System Settings sync uses. If that can't be scripted, write the
     greeter's config under `/var/lib/plasmalogin` directly, owned by `plasmalogin`.
  4. Install the current span tile as the login wallpaper.
  5. Ask, then `systemctl disable cosmic-greeter` (or whatever step 2 found) and
     `systemctl enable plasmalogin`. This takes effect at the next boot or logout, and the script
     says so. It never stops the running greeter or session.
- `setup/login.sh undo`: re-enables the recorded display manager, disables `plasmalogin`, and
  leaves the PLM package installed. Called by `setup/uninstall.sh` when the state file exists.
- **Keeping the wallpaper in step:** a root-owned helper `/usr/local/libexec/alanos-login-wallpaper`
  copies one image into the greeter's wallpaper location. It accepts only a regular file under
  the invoking user's `~/Pictures/Wallpapers/spans/` (resolved path, no symlinks out) and only
  image types. A polkit rule lets the installing user run just this helper without a password.
  `wallpaper-span` calls the helper after each rotation if it's installed. This is a small,
  optional edit to a script outside the repo. Document it, and skip it silently if the helper is
  absent. The undo removes the helper and the rule.

### 3. Safety and verification

- Lock: test in `kscreenlocker_greet --testing` for both variants and with a wrong then right
  password. Then do a real lock on Venus while a second way in is available (a TTY login).
- Login: before switching, run the greeter nested or in testing mode if PLM supports it. Check
  `plasmalogin` service status, then switch. Before the first reboot, tell Alan how to get back
  if the login screen fails: Ctrl+Alt+F3, log in, then run `setup/login.sh undo` or
  `sudo systemctl enable --force cosmic-greeter`.
- Steps that need sudo are run by Alan with `!` in the prompt.

## Left to the builder

- Exact QML edits, sizes and blur amount, within the visual target.
- Whether the lock screen clock style uses Inter weights or the font Alan-OS already sets.
- The exact greeter-settings sync mechanism, within the order of preference above.
- README section and screenshots of the new lock screen (anonymous, like the existing ones).

## Open risks

- The lock screen loading route (1a/1b) is unverified. If neither works, stop and ask Alan.
- PLM is new (6.8.x). Its config format and sync paths may change between releases, so
  `setup/login.sh` should check them rather than assume.
