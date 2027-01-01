# Night Light, Game mode, Focus mode, wallpaper accent, Quick Look

Approved by Alan on 2027-01-01. Automatic light/dark was dropped at his request ("sounds annoying").

**Why:** Night Light should visibly cut blue light and keep to a schedule, as on a Mac. The other four
make the desktop step back while working or playing, and add two Mac comforts.

## Approaches
- **Night Light:** KWin's own (picked: already scheduled by sunrise/sunset, works on the HDR monitor,
  confirmed by Alan with a 3400 K preview) or a separate tool such as wlsunset (KWin doesn't support its protocol).
- **Modes:** programs that hold Plasma's own inhibitions (picked: released by themselves if a program
  dies) or writing settings and putting them back (can be left stuck).
- **Quick Look:** a small Alan-OS previewer in QML (picked: matches the glass, no new packages) or
  GNOME's Sushi (GNOME look, more packages, made for Nautilus).

## Behaviour
1. **Night Light.** 3400 K at night, unless the user has chosen a temperature. The Control Centre tile:
   by day, warm now and stay warm until sunrise; at night, off until the next sunset; clicking again
   cancels. The schedule then carries on, also after a reboot or sleep. A row under the tiles shows the
   status ("Starts at 5:30 PM", "On until 7:00 AM", "On until sunrise", "Off until sunset") and a warmth slider that previews
   while dragged. Super+Ctrl+N does the same as the tile.
2. **Game mode.** Starts and stops with Steam games. Performance power profile, notifications silenced,
   wallpaper rotation paused; then back to what it was. A loaded local AI model is only offered for
   unloading, never unloaded unasked.
3. **Focus mode.** Super+Ctrl+D (Super+Ctrl+Z, first proposed, is Zoom In) or the logo menu.
   Notifications silenced, menu bars hidden, Herdr forward on the centre screen, other screens at 30%.
   Again: everything back.
4. **Wallpaper accent.** Off by default, switched in the logo menu. The main screen's wallpaper gives the
   hue; saturation and lightness are fixed so text stays readable. The dock dot stays teal, so the dock never restarts.
5. **Quick Look.** Space in Dolphin previews images, PDFs, text, video and audio on glass; Space or Esc closes.

**Not included:** automatic light/dark; the System Display keeps its own teal.
**Must not happen:** anything left dimmed, silenced or hidden after a crash, logout or reboot.
