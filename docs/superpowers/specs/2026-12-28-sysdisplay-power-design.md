# System display: CPU power and a CPU+GPU total

Approved by Alan 2026-12-28.

**Why:** see at a glance what the PC draws, especially in games or with a local model running.

**Goals**
- CPU watts beside the CPU's other numbers in all four styles, as the GPU has.
- One measured total, always labelled `CPU+GPU` so it doesn't pass for the whole PC.
  Panels: top bar. Glass column: the small line under the clock, replacing the host and OS names (all three don't fit).
  Floating type: the end of the small line under the date.
- A Power graph in the CPU's history card.

**Constraints**
- The kernel's energy counter (`/sys/class/powercap/*/energy_uj`, package domain) is root-only,
  because fine-grained power readings can leak information. `setup/cpu-power.sh` gives the `wheel`
  group read access, now and at boot, with an undo.
- Without that access CPU watts, the total and the Power graph are hidden: no blanks, no false zeros.
- The counter wraps; a wrap, a restart or a long gap must not draw a spike.

**Non-goals:** power of the board, drives, monitors or PSU losses.

**Approaches:** measured CPU+GPU (picked: real numbers for the two parts that change most);
a whole-PC estimate (partly made up); a smart plug or UPS (real, needs hardware).
