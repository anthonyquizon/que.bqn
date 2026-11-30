# Representations

> AI-generated design notes (Claude). A catalogue of ways ¿qué.bqn? could draw
> values when debugging, beyond the heatmap. Companion to
> [visualising-over-time.ai-generated.md](visualising-over-time.ai-generated.md).

The heatmap covers "numbers on a grid". These cover other shapes of data and
other questions, roughly in order of usefulness.

**Suggested build order:** shape-annotated expressions (1) first, since it
reuses the bytecode taps and targets the most common kind of BQN bug. Then
braille booleans (2) and per-value colours (3), which are cheap alternatives
to the heatmap's colouring. Then the flame graph (6), once traces get long.

---

## 1. Shapes annotated on the expression

Most BQN bugs are shape bugs. The bytecode taps can record every intermediate
value, not just function arguments, so the expression can be drawn as a tree
(the way the BQN docs draw trains) with each node labelled by the shape it
produced:

```
   +˝ ∘ (×˘ ⎉1) ⟜ ⍉
   │      │      └ 3‿4 → 4‿3
   │      └ 4‿3 , 3‿4 → 4‿3‿4   ← expected 4‿4?
   └ 4‿4
```

- The first node where the shape goes wrong is visible without printing values.
- Selecting a node opens the full array view for that intermediate value.
- The instruction → source position table from the compiler output places the
  labels under the right glyphs.

## 2. Braille dots for booleans and plots

Braille characters hold 2×4 dots per cell, 8× denser than one cell per value.

- **Boolean masks** (`/`, `∊`, `=`, `⍷`):

  ```
  ⣿⣿⡇⠀⠀⢸⣿⣿⣿⠁⠀⠀⣿   ← a 4×26 mask in one row
  ```

- **Line or scatter plots** of a 1-D numeric list: a higher-resolution
  sparkline with a real y-axis, for inspecting one frame rather than skimming
  history.

Braille renders less reliably across fonts than block characters, so keep a
block-character fallback.

## 3. One colour per distinct value

For small integers, labels, characters and enum-like data, a gradient is
misleading: `3` isn't "more" than `2`, just different. Colour by `⊐` (each
distinct value gets its own colour) with a legend:

```
██▓▓██░░░░██▓▓   ■0 ■1 ■2
```

Good for the results of `⊐` and `⊒`, the keys passed to `⊔`, and token kinds in
a tokenizer. Choose automatically when there are few distinct values relative
to the array size.

## 4. Segments for runs and groups

A lot of BQN code splits a list into pieces: `⊔`, `/` with counts, `+``
scans that build boundaries. Show the pieces as coloured segments with lengths:

```
␛[A é ab␛[1;5C
└─┘ │ │└────┘
 3  1 1   6      ← how Input grouped the bytes
```

For grouping, the same idea becomes a **bar chart of group sizes**, so empty
and oversized groups stand out.

## 5. Permutations as scatter plots

Results of `⍋`, `⍒` and `⊏` with permutation indices are hard to read as
numbers. Plot index against value (braille):

- sorted → a diagonal line;
- reversed → the opposite diagonal;
- a stable sort with a mistake → a broken step.

For small cases, cycle notation (`(0 3 2)(1 4)`) works too.

## 6. Flame graph of the call trace

The call tree, rotated: time runs left to right, depth goes downwards, and the
width of each bar is the number of events (or time, if CBQN's profiler is
involved):

```
Input────────────────────────────────────
 Input(␛)─────────────── Input(Ã)──
  e Input([)──────────
   e Input(A)
```

Deep recursion, unbalanced branches and hot clauses are visible at a glance,
and it scales to traces far too long to read as a tree.

## 7. Cell frames for rank and each

For `˘`, `⎉`, `¨` and `⌜`, draw a grid where each box is the cell the function
receives, to check which axis is actually being mapped:

```
┌───┬───┬───┐
│▓▓▓│▓▓▓│▓▓▓│  ⎉1 on 2‿3‿3: 6 cells of shape 3
├───┼───┼───┤
│▓▓▓│▓▓▓│▓▓▓│
└───┴───┴───┘
```

## 8. Sparklines

One character per frame from `▁▂▃▄▅▆▇█` (`lower` in `lib.bqn`): a map of the
whole history, used to find where something happened and jump there.

```bqn
lower ← @+9600+1+↕8
Spark ← { d←(⌈´𝕩)-m←⌊´𝕩 ⋄ lower⊏˜⌊0.5+7×(𝕩-m)÷d+0=d }   # values → ▁…█
Pool  ← { (⌊𝕨×(↕≠𝕩)÷≠𝕩) ⌈´¨∘⊔ 𝕩 }                       # 𝕨 buckets, max of each
```

**What each frame is reduced to:**

| Frames from | Useful per-frame value |
|---|---|
| Array history (`Que` tap) | cells changed since last frame (default), or mean / sum |
| Call trace | recursion depth, or argument size (`≠𝕩`) |
| Fuzz run | new coverage per case |

**Pooling hides things.** With more frames than columns, each character stands
for a bucket. For 60 frames of `1` with a single `0`:

```
max per bucket: ▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁   ← the dip disappears
min per bucket: ████████▁███████████   ← the dip shows
```

- Pick the reduction to suit the metric (max for spikes, min for drops), or
- draw a min/max band with half-blocks (`Half`): top half = max, bottom half = min.
- Draw errors and failures as separate marks that are never pooled away.

**Interaction:** highlight the current frame (or its bucket), jump keys for
next/previous spike, change or failure, zoom to a window around the cursor,
and a scale label such as `(¯2.1…8.4, 3 frames/char)`.

## 9. Smaller variations

- **Value distribution:** a histogram (`▁▃█▅▂`) next to the heatmap legend, so
  outliers that squash the colour scale are obvious.
- **Type map:** each cell coloured by type (number, character, nested array,
  function). Catches the `0`-vs-`@` problem from `Input`.
- **Nesting diagram:** nested boxes labelled with shapes instead of values, for
  deep or ragged data.
- **Side-by-side diff:** before and after with a change mask, for when two
  specific frames matter more than the whole history.

---

## Choosing a representation automatically

A rough default, which the user can override with a key:

| Value | Default view |
|---|---|
| Boolean array | braille mask (2) |
| Few distinct values | per-value colours (3) |
| Permutation of `↕n` | scatter plot (5) |
| Numeric, rank ≥ 2 | heatmap |
| Numeric list | braille line plot (2) |
| Character list | text with control pictures |
| Nested / ragged | nesting diagram (9) |
