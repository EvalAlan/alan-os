# Alan-OS polish pass

Approved by Alan on 2027-01-01 from a menu-by-menu and bar-by-bar review. Small fixes, no new features
beyond one menu entry. The System Display's CPU power work is separate.

## What changes

- **Control Centre:** brightness and Night Light work on Plasma 6.4 and later (the widget only knew
  "6.4"). The slider is a percentage and sets every monitor that supports it. Night Light shows KWin's
  real state. Screenshot selects an area, with the popup closed first. The icon gets space beside the clock.
- **Logo menu:** "Force Quit a Window…", "Pause/Resume Wallpaper Rotation", "Keyboard Shortcuts" (only when
  the optional shortcuts are installed), and Software… opens the app named in `launchers.conf`.
- **Top bars:** app name, menus and clock share one size. Every bar names the active app, because Plasma's
  menus already belong to it on every screen.
- **Dock:** colours come from the palettes and follow light/dark.
- **Shortcut list and README:** "Super" throughout.

## Approaches for the dock colours

1. **Watch the colour scheme with a systemd path unit (chosen).** Catches every way of switching:
   Control Centre, System Settings, `install.sh`. Costs one short script run when `kdeglobals` changes.
2. Have the Control Centre's switch also recolour the dock. Simpler, but misses the other ways.
3. Patch Crystal Dock to follow the system. Best result, but needs a rebuilt package on every PC.

Only the four colour keys in `appearance.conf` are rewritten, so zoom size and the rest stay as set.
Crystal Dock reads its colours at start, so it restarts when they change. Other colour schemes are left alone.
