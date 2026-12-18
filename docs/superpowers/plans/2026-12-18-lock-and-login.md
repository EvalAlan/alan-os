# Alan-OS Lock Screen and Login Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the Plasma lock screen the Alan-OS glass look and move Venus's login to Plasma Login Manager with Alan-OS colours, fonts, cursor and span wallpaper, all reversible.

**Architecture:** `build.sh` generates a patched copy of the installed lock screen QML (`src/lockscreen.py`), and the installer loads it through whichever package route Task 1 proves safe. `setup/login.sh` handles the system-level switch to PLM with remembered state and an undo. A small root helper with a polkit rule keeps the login wallpaper in step with `wallpaper-span`.

**Tech Stack:** Bash, Python 3 (stdlib only, `unittest`, run with `-I`), Plasma 6.8 QML, KPackage, systemd, polkit, plasma-login-manager 6.8.4.

**Spec:** `docs/superpowers/specs/2026-12-18-lock-and-login-design.md`

## Global Constraints

- Never risk being unable to unlock or log in. The locker's built-in fallback must stay reachable, and the shipped QML must never hide the password field.
- Do not copy the whole shell package into `~/.local/share/plasma/shells/org.kde.plasma.desktop`.
- Every system-level step asks first. Sudo commands are run by Alan with `!` in the prompt. Never stop the running greeter or session.
- Settings Alan-OS changes go through `cfg`/`remember` in `setup/lib.sh`. System state goes in `$ALANOS_STATE`. `setup/uninstall.sh` undoes everything.
- Generated parts come from installed system files at build time. If an anchor is missing, skip with a warning and keep the stock lock screen.
- Python runs with `python3 -I`. No new dependencies.
- The repo is public: no personal names, paths or hostnames in code, tests or README. Screenshots must be anonymous.
- Non-Arch or no PLM available: `setup/login.sh` prints what to install and exits 0.
- Do not add Claude/Anthropic attribution to commits.

## Review Focus

1. **Plasma updates the lockscreen QML** (anchors moved). Expect a warning at build time and the stock lock screen afterwards, never a half-patched one. Test: `test_missing_anchor_raises` and `test_build_skips_on_patch_failure` (Task 2).
2. **Light variant.** `./install.sh --light` must produce a readable lock screen using light palette values. Test: `test_light_palette_values_used` (Task 2).
3. **Wallpaper helper given a hostile path** (symlink out of the spans folder, `..`, a non-image, a directory). Expect a refusal with exit 2 and nothing copied. Tests in Task 4.
4. **Re-running `setup/login.sh`** after it has already switched. It must not overwrite the recorded original display manager with `plasmalogin`. Test: `test_state_not_overwritten` (Task 3).
5. **Undo when cosmic-greeter has since been uninstalled.** Undo falls back to printing the manual recovery steps and exits non-zero rather than leaving no display manager silently. Test: `test_undo_missing_dm` (Task 3).

---

### Task 1: Prove how a patched lock screen gets loaded (spike, no product code)

**Files:**
- Create: `docs/superpowers/notes/2026-12-18-lockscreen-loading.md` (findings)

**Interfaces:**
- Produces: the chosen install route, either `ROUTE=separate-shell` with a package id `org.alanos.lockscreen` and the config key that points the locker at it, or `ROUTE=overlay` with the exact files the overlay must contain. Tasks 2 and 5 read this note.

- [ ] **Step 1:** Copy the system `lockscreen/` into a scratch shell package `org.alanos.lockscreen` (metadata `KPackageStructure: Plasma/Shell`, only `contents/lockscreen`) under a scratch `XDG_DATA_HOME`. Change one visible string. Run `kscreenlocker_greet --testing --shell org.alanos.lockscreen`. Expected: the changed string shows, and Escape/the test-mode exit closes it.
- [ ] **Step 2:** Find whether the real locker can be pointed at that shell id without changing plasmashell's shell. Check `kscreenlockerrc`, `PLASMA_DEFAULT_SHELL` handling in ksmserver/kscreenlocker source for 6.8, and any `[Greeter] Theme` or `Shell` key. Record the answer.
- [ ] **Step 3:** If Step 2 finds no route, test the overlay. Put a user-local `org.kde.plasma.desktop` holding only `metadata.json` and `contents/lockscreen`, start a nested plasmashell (`plasmashell --replace` in a nested KWin, not the real session), and check that the desktop still loads its other files from the system package. Expected: desktop and panels load normally.
- [ ] **Step 4:** If neither route works, stop and report to Alan (spec anti-goal). Otherwise write the note with the route, the exact paths and keys, and the commands that proved it.
- [ ] **Step 5:** Commit the note: `git commit -m "Notes: how Alan-OS can load its own lock screen" -- docs/superpowers/notes/2026-12-18-lockscreen-loading.md`

### Task 2: Generate the Alan-OS lock screen in `build.sh`

**Files:**
- Create: `src/lockscreen.py`, `tests/test_lockscreen.py`, `tests/fixtures/lockscreen/` (a copy of the 6.8.4 QML files)
- Modify: `build.sh`, `palette.env`, `palette-light.env`

**Interfaces:**
- Consumes: the Task 1 route (it decides the output layout).
- Produces: `src/lockscreen.py SRC_DIR OUT_DIR` exits 0 and writes the patched files, or exits 3 with `lock screen: anchor not found: <name>` on stderr and writes nothing. In Python, `patch(src: Path, out: Path, palette: dict[str, str]) -> None` raises `AnchorError(name)`. `build.sh` writes `build/lockscreen/<id>/` per variant, or prints the warning and omits it.
- New palette keys (both files): `LOCK_CARD_OPACITY` (dark `0.55`, light `0.70`), `LOCK_CARD_RADIUS` (`18`), `LOCK_CLOCK_SIZE` (`96`, px), `LOCK_BLUR` (`32`). Card colour is `BAR_COLOR` and the focus ring is `ACCENT`. Reuse the existing names in each palette file.

- [ ] **Step 1: Write failing tests** in `tests/test_lockscreen.py` (`unittest`, fixtures copied from `/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/`):
  - `test_patch_produces_card`: the output `MainBlock.qml` contains `radius: 18` and the dark `BAR_COLOR` with opacity `0.55`.
  - `test_clock_size`: the output `LockScreenUi.qml` sets the clock's font pixel size to `96` and keeps `Clock {`.
  - `test_password_field_kept`: the output still contains every `id:` that appears in the input `MainBlock.qml` (no element removed), and the password field `visible` binding is unchanged.
  - `test_light_palette_values_used`: patch with values parsed from `palette-light.env` and assert the light `BAR_COLOR` and `0.70` appear.
  - `test_missing_anchor_raises`: delete the `Clock {` line from a fixture copy. `patch` raises `AnchorError("clock")`, and the out dir is not created.
  - `test_qmldir_and_unchanged_files_copied`: `qmldir`, `config.xml` and `PasswordSync.qml` are byte-identical in the output.
- [ ] **Step 2:** Run `python3 -I -m unittest tests/test_lockscreen.py -v`. Expected: FAIL (module missing).
- [ ] **Step 3:** Implement `src/lockscreen.py`. Make anchored `str.replace` edits with an asserted count of 1 each, build into a temp dir and move it into place only when every anchor matched (same style as `src/popups.py`). Visual target is in the spec: thin clock with the date above, avatar and name, glass card behind the field, teal focus, glass media controls, and blur `LOCK_BLUR` on the wallpaper.
- [ ] **Step 4:** Run the tests. Expected: PASS.
- [ ] **Step 5:** Add `test_build_skips_on_patch_failure`. It runs `build.sh` with `ALANOS_LOCKSCREEN_SRC` pointed at a broken fixture, then asserts exit 0, the warning on stderr, and no `build/lockscreen`. Add the `ALANOS_LOCKSCREEN_SRC` override (default `system_asset plasma/shells/org.kde.plasma.desktop/contents/lockscreen/LockScreenUi.qml` dirname) and the call into `variant()` in `build.sh`. Run it. Expected: PASS.
- [ ] **Step 6:** Visual check. Install the build output to the scratch route from Task 1 and run `kscreenlocker_greet --testing` (with `--shell` if the route is a separate shell) for dark, then light. Try a wrong password, then the right one. Expected: the look matches the spec sketch, the error is shown, and it unlocks.
- [ ] **Step 7:** Commit `src/lockscreen.py tests/ build.sh palette.env palette-light.env` with the message "Generate the Alan-OS lock screen from the installed Plasma one".

### Task 3: `setup/login.sh` (switch to Plasma Login Manager and undo)

**Files:**
- Create: `setup/login.sh`, `tests/test_login.sh` (bash, stubs `systemctl`, `pacman`, `sudo` on `PATH`)
- Modify: `setup/uninstall.sh`, `install.sh` (offer it as an optional extra after Crystal Dock, asks first)

**Interfaces:**
- Produces: `setup/login.sh [--yes] [--dry-run]` and `setup/login.sh undo [--yes]`. The state file `$ALANOS_STATE/login-dm` holds the original display manager unit name. `setup/uninstall.sh` calls `setup/login.sh undo` when the file exists.
- Consumes: `cfg`/`remember`, `ALANOS_STATE` from `setup/lib.sh`, and `alanos-login-wallpaper` from Task 4 (optional; skip if absent).

- [ ] **Step 1: Write failing tests** in `tests/test_login.sh` (each test runs with a temp `XDG_STATE_HOME` and a stub dir that logs calls to `calls.log`):
  - `test_records_original_dm`: stub `systemctl` reports `display-manager.service -> cosmic-greeter.service`. After `--yes`, `login-dm` = `cosmic-greeter.service`, and the log has `disable cosmic-greeter.service` then `enable plasmalogin.service`, with no `stop`.
  - `test_state_not_overwritten`: run twice (the second time the stub reports `plasmalogin.service`). `login-dm` is still `cosmic-greeter.service`.
  - `test_no_plm_non_arch`: no `pacman` and no PLM unit. Exit 0, prints "plasma-login-manager", and no `enable` call.
  - `test_undo_restores`: undo enables `cosmic-greeter.service`, disables `plasmalogin.service`, and removes `login-dm`.
  - `test_undo_missing_dm`: the stub says `cosmic-greeter.service` doesn't exist. Undo exits 1 and prints the TTY recovery steps (Ctrl+Alt+F3, `sudo systemctl enable --force <dm>`).
  - `test_dry_run_changes_nothing`: there are no non-query `systemctl` calls and no state file.
- [ ] **Step 2:** Run `bash tests/test_login.sh`. Expected: FAIL.
- [ ] **Step 3:** Implement `setup/login.sh` following the spec's steps 1–5. Greeter settings: first try the PLM sync path found in the KCM (inspect `kcmplasmalogin_authhelper` on the installed package). Otherwise write `kdeglobals` (ColorScheme, AccentColor, fonts), `kcminputrc` (cursorTheme) and the icon theme into `/var/lib/plasmalogin/.config/`, owned by `plasmalogin:plasmalogin`. Before switching, print the recovery steps.
- [ ] **Step 4:** Run the tests. Expected: PASS.
- [ ] **Step 5:** Wire `install.sh` (prompt "Use Plasma Login Manager for the login screen? (needs sudo)") and the `setup/uninstall.sh` undo, including the `--dry-run` text. Run `setup/uninstall.sh --dry-run`. Expected: it lists "login screen: switching back to cosmic-greeter.service".
- [ ] **Step 6:** Commit `setup/login.sh tests/test_login.sh install.sh setup/uninstall.sh` with the message "Optional Plasma Login Manager login screen with undo".

### Task 4: Login wallpaper helper and polkit rule

**Files:**
- Create: `setup/login/alanos-login-wallpaper` (Python, root-owned when installed to `/usr/local/libexec/`), `setup/login/49-alanos-login-wallpaper.rules`, `tests/test_login_wallpaper.py`
- Modify: `setup/login.sh` (installs and removes both files), README

**Interfaces:**
- Produces: `alanos-login-wallpaper IMAGE`, run with `pkexec`. It exits 0 after copying, or exits 2 with a reason and copies nothing. The core is `validate(image: Path, user_home: Path) -> Path` (raises `ValueError`) and `install(image: Path, dest_dir: Path) -> Path`. `PKEXEC_UID` identifies the caller's home.
- The polkit rule allows only `/usr/local/libexec/alanos-login-wallpaper`, only for the user who ran `setup/login.sh`, with no password.

- [ ] **Step 1: Write failing tests** with a temp home that contains `Pictures/Wallpapers/spans/`:
  - `test_accepts_png_in_spans`: a valid PNG (magic bytes) is returned resolved.
  - `test_rejects_symlink_escape`: a symlink in spans pointing to `/etc/shadow` raises `ValueError`.
  - `test_rejects_dotdot`: `spans/../secret.png` raises `ValueError`.
  - `test_rejects_non_image`: a `.png` named file with text content raises `ValueError`.
  - `test_rejects_directory`: raises `ValueError`.
  - `test_install_replaces_atomically`: `install` writes into `dest_dir` through a temp file plus `os.replace`, mode 0644, and the previous file is gone.
- [ ] **Step 2:** Run `python3 -I -m unittest tests/test_login_wallpaper.py -v`. Expected: FAIL.
- [ ] **Step 3:** Implement the helper. Check the magic bytes for PNG, JPEG and WebP. The destination is the greeter wallpaper path found in Task 3. Write the polkit rule.
- [ ] **Step 4:** Run the tests. Expected: PASS.
- [ ] **Step 5:** Document the optional one-line hook for `wallpaper-span` in the README: `command -v pkexec && [ -x /usr/local/libexec/alanos-login-wallpaper ] && pkexec /usr/local/libexec/alanos-login-wallpaper "$tile"`. Applying it to Alan's `~/.local/bin/wallpaper-span` happens in Task 5, not in the repo.
- [ ] **Step 6:** Commit the helper, rule, tests, `setup/login.sh` and README with the message "Keep the login wallpaper in step with the wallpaper span".

### Task 5: Install the lock screen, then roll out on Venus

**Files:**
- Modify: `install.sh`, `setup/uninstall.sh`, `README.md`, `docs/screenshots/` (new anonymous `05-lock.jpg`)

**Interfaces:**
- Consumes: the Task 1 route, `build/lockscreen/<id>/` (Task 2), and `setup/login.sh` (Tasks 3–4).

- [ ] **Step 1:** `install.sh` installs `build/lockscreen/<id>` by the Task 1 route and records any key it changes with `cfg`. `setup/uninstall.sh` removes it. Run `./install.sh`, then `kscreenlocker_greet --testing`. Expected: the Alan-OS lock screen. Run `setup/uninstall.sh --dry-run`. Expected: it lists the lock screen removal.
- [ ] **Step 2:** Real lock on Venus (Super+L) with a TTY available. Expected: Alan-OS lock screen, span tile blurred, unlocks with the password. Then `./install.sh --light` and repeat.
- [ ] **Step 3:** Ask Alan to run `! setup/login.sh` (installs PLM, asks, switches). Before he reboots, check `systemctl is-enabled plasmalogin` = `enabled` and `cosmic-greeter` = `disabled`, and give him the recovery steps.
- [ ] **Step 4:** After Alan logs out or reboots, he confirms the login screen shows Alan-OS colours, Inter, the cursor and the span tile, and that a COSMIC session is still listed. Apply the `wallpaper-span` hook and run `wallpaper-span next`. Expected: the login wallpaper file changes (check its mtime).
- [ ] **Step 5:** Add a README section "Lock screen and login" (what changes, `setup/login.sh`, undo, recovery) and an anonymous lock screen screenshot captured in the isolated demo session. Commit with the message "Alan-OS lock screen, README and screenshot". Update the Obsidian Alan-OS note and session handoff.
