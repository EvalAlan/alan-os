.pragma library
// CPU watts from two readings of the kernel's energy counter, { uj, max, at }: microjoules used so
// far, where the counter starts over, and the time in seconds. NaN when the two can't be compared:
// no earlier reading, a long gap (sleep), or a counter that was reset rather than wrapped.
function watts(before, now) {
    if (!before || !now) return NaN;
    const seconds = now.at - before.at;
    if (!(seconds >= 0.5 && seconds <= 30)) return NaN;
    let used = now.uj - before.uj;
    if (used < 0) used += now.max;
    const w = used / 1e6 / seconds;
    return w >= 0 && w < 1000 ? w : NaN;
}
