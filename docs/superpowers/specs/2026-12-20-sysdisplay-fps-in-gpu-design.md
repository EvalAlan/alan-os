# System display: game frame rate inside the GPU box

Date: 2026-12-20. Status: approved by Alan, 2026-12-20 (option B, after seeing renders of options A, B and C).

## Intent

Alan feels the frame rate belongs with the GPU, not in its own header or section. While a game runs, each style shows FPS as part of its GPU block. When no game runs, nothing changes from today.

## Approaches considered

- A: the GPU ring shows FPS while gaming, and load moves to the small text. Clean, but GPU load loses its ring while playing.
- **B (chosen):** a third big number, "118 fps", beside load and temperature, with one graph for load and frame rate.
- C: a teal game card inside the GPU box. Everything stays visible, but it's busier. Claude's pick; Alan chose B.

## Design

- **Instrument panel, GPU tile, while gaming:** ring (6u, smaller) | temperature (sub "jct N°") | 1px divider | Big "N fps" in accent, sub "N.N ms". The game name goes on a caption line under that row. The trend shows GPU load (gpu colour, filled, gridlines) with the FPS line overlaid (accent, unfilled, its own scale). The legend reads "● load ● fps" and the right side shows "low N" (the minimum FPS in the history). When not gaming, the tile is as now (ring 7u, "edge · jct", the "load · last 90 s" trend).
- **Panel header:** the FPS, game name and frame-time graph are removed. procs and threads always show.
- **Glass column:** the separate FPS section is removed. While gaming, the GPU header detail is "N fps · N W · " + temperature, with "fps" in accent, and the FPS line is overlaid on the GPU graph.
- **Floating type:** the separate FPS line is removed. While gaming, the GPU line's sub is "N fps · N W · T° · VRAM", and the FPS line is overlaid on its graph.
- The FPS line's scale is its own peak, so it isn't readable against the load percentages. The legend and "low N" carry the numbers.

## Non-goals

No refresh-rate detection, no 1%-low percentile (the "low" is the minimum of the 90-second history), and no setting to switch it off.
