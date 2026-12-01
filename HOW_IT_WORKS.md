# How Moonlit Fan unfolds

## Begin at the hinge

In `moonlit_fan.py`, `run()` reads a monotonic clock. Over 4.2 seconds, `t * t * (3 - 2 * t)` eases the opening angle from the folded pose to the open pose. The slow start lets you see the narrow stack before the fan gathers speed. The slow finish gives the outer sticks time to settle.

## Put the painting on paper

The transparent PNG in `assets/moon-print.png` contains the mountain, sun, and blossoms. In `paint_paper()`, each paper face clips a slice of that print. The `ray()` function gives its corners depth. Neighboring fold edges alternate between ridge and valley. A second, faint highlight stays visible between the characters. The bamboo ribs and pink tassel are drawn separately in `swatch()`.

## Read the scene as type

The view samples color and opacity on a 172 × 78 grid. For each occupied cell, it compares the brightness of neighboring cells. A strong change selects an edge character such as a slash or bracket. Away from edges, the color selects the alphabet. `086%89` fills the sun, while `234=7` gives the mountain its blue texture. The paper uses spaces and punctuation so the dark ground shows through. pygame-ce draws the chosen glyph in a system monospace font. Repeated glyphs of the same color share a cached surface.

## Try an edit

- **Timing.** Change `SECONDS` from `4.2` to `7` to slow down the gesture.
- **Silhouette.** Reduce `SPREAD` from `1.36` to `1.1` to leave the fan partly closed at the end.
- **Paper texture.** In `Fan.frame()`, find the two short punctuation strings next to `fold`. Replace a space with a colon to make the paper denser.

Save the source and restart the program to see your change.
