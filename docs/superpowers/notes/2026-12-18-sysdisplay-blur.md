# How the system display blurs the wallpaper

Spike on Venus, 2026-12-18 (Plasma 6.8, Wayland, 2× scale).

- A desktop widget's item sits under this chain: `BasicAppletContainer` → `AppletsLayout` → `FolderViewDropArea` → `ContainmentItem` (the desktop) → … The `ContainmentItem` has a property `wallpaper`, which is the `WallpaperItem`. `wallpaperItem` and `Plasmoid.containment.wallpaperGraphicsObject` are both unusable from an applet: the first is undefined, the second is null.
- `wallpaper` is null for the first moments after plasmashell starts. Walk the parents on a repeating timer until it's found.
- A `ShaderEffectSource { sourceItem: wallpaper; sourceRect: card mapped into wallpaper }` blurred by `MultiEffect { blurEnabled: true; blur: 1.0; blurMax: 64 }` gives clean frosted glass. It follows wallpaper changes because it's a live source on the real wallpaper item.
- Plasmashell caches QML. To load changed QML, restart it with `systemctl --user restart plasma-plasmashell`. After about 5 restarts in a row, systemd refuses to start it. Recover with `systemctl --user reset-failed plasma-plasmashell && systemctl --user start plasma-plasmashell`.
