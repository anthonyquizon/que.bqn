# Visualising values over time

> AI-generated design notes (Claude), from a discussion about how ¿qué.bqn? should
> show multi-dimensional arrays, and program behaviour, over time when debugging.

The goal: show the *shape* of what's happening graphically and compactly, so
debugging isn't a wall of text. A single viewer with a time axis, scrubbed with
the arrow keys, covers two kinds of frame:

1. **Array snapshots**: a heatmap of a value as it changes (loop iterations, folds).
2. **Call events**: a trace of which clause ran, with what arguments, returning what.

Fuzzing (Part 3) is a separate step whose reports open in the same viewer.

---

## Part 1: Arrays over time

### Time is just another axis

If all snapshots have the same shape, a history is an array one rank higher,
with time as the leading axis. Scrubbing means selecting a major cell
(`t⊏h`), the existing formatting still works on each frame, and BQN gives
diffs for free (`»⊸≠` along time).

Histories whose shape changes (e.g. a list growing in a loop) are kept as a
list of frames. Each frame is drawn inside the largest shape seen so far, and
cells that don't exist yet get a distinct mark (a dim `·`), so "not there"
looks different from "zero". The shape changing over time then shows up as a
picture too.

**Capturing frames:** a tap, `Que`, that records `𝕩` and returns it unchanged.
It can go into a pipeline or loop body without changing anything else, and the
viewer opens at the end.

### Normalise across all frames

Scaling each frame to its own min and max makes colours flicker while scrubbing
and hides real changes (a frame where everything doubled looks the same as the
one before). The default should be **global** min and max across the history,
with a key to switch to per-frame scaling. Always show a legend with the real
numbers.

Normalisation must subtract the minimum and guard against a constant array:
`(𝕩-m)÷1⌈(⌈´𝕩)-m←⌊´𝕩` (on the flattened array).

### More information per cell

- `" ░▒▓█"` gives only 5 levels.
- Drawing `▀` with a truecolor foreground for one row and background for the row
  below (`Half` in `lib.bqn`) puts 2 vertical pixels in each character cell in
  full colour. A matrix becomes half as tall, which is the biggest
  compression win.
- Keep shade characters as a fallback when the terminal has no colour or output
  is piped.

### Arrays of rank 3 and up

Instead of stacking every 2-cell, show one 2-D slice and navigate:

```
 t 12/40  ▁▂▂▃▅▆▇▇█▇▅▃▂▁▁▂▃▄▅▆   ← time sparkline, current frame marked
 shape 2‿2‿3‿9   axes [0 1 | 2 3]   slice 1‿0
 ▀▀▀▀▀▀▀▀▀        ← 3×9 heatmap, half-blocks
 ▀▀▀▀▀▀▀▀▀
 min 0  max 99   cursor ⟨1,0,2,4⟩ = 57
```

- `←→` scrubs time, `↑↓` steps through the next leading axis, and a key such as `r`
  rotates which axes are on screen (a `⍉`).
- For small rank-3 or rank-4 arrays, lay the slices out as a small-multiples
  grid when it fits.

### Debugging features

- **Diff mode:** highlight cells that changed between t−1 and t, or colour by the change
  (diverging red/blue around 0).
- **Cursor and inspector:** the heatmap gives the shape, and a movable cursor shows
  the exact value and index. The overview is a picture, with numbers only
  where you ask for them.
- **Time sparkline:** one `▁▂▃…` character per frame (mean, or count of changed cells)
  so you can spot interesting frames and jump to them.
- **Large arrays:** downsample to the terminal size by max/mean pooling over blocks, and say
  so in the header ("4× pooled").

### Values that aren't numbers

- Booleans: 2 colours.
- Characters: the actual glyph.
- NaN and ∞: a reserved colour that isn't on the gradient.
- Nested arrays: show only the shape, or drill in with Enter.
- **Colour by type as well as value**, so `0` and `@` never look alike (see
  Part 2 for why this matters).

### Terminal mechanics

- Alternate screen `e∾"[?1049h"`, and redraw by moving the cursor home `e∾"[H"`.
- `•term.RawMode 1` so `•term.CharN` gets keys as they're pressed.
- Arrow keys arrive as `ESC [ A/B/C/D`.

---

## Part 2: Control flow over time (call traces)

Some code has no interesting arrays at all. `Input` in `que.bqn` is a good
example: it works on a few bytes at a time, and bugs come from which clause
matched and how the recursion joined the pieces back together. Here the time
axis is still useful, but each frame is a **call**.

### What a trace would show

Pressing ↑, then typing `é`, then calling `Input` with nothing pressed:

```
Input @                     #1  𝕊@
├ Input '␛'                 #2  𝕩=e
│ ├ e Input '['             #9  not final, keep reading
│ │ ├ e Input 'A'           #8  final byte → 'A'
│ │ └ → "[A"
│ └ → "␛[A"
└ → "␛[A"

Input @                     #1
├ Input 'Ã'                 #4  2-byte lead → FromUTF8
└ → "é"

Input @                     #1
├ Input 0                   #3  ← 0 is a number, not a char
└ → ⟨0⟩                         ← probably not what you meant
```

### Bugs this surfaces in `Input`

CBQN's `•term.CharN` (`src/builtins/sysfn.c`, `tCharN_c1`) returns the byte as
a **character**, or the **number `0`** when no input is waiting.

- **No key pressed → `⟨0⟩`:** every number sorts before every character, so
  `0<@+128` is true and clause 3 returns `⟨0⟩` instead of `@`.
- **UTF-8 race:** if the bytes after a multi-byte lead haven't arrived yet, a
  `•term.CharN@` inside the `•FromUTF8` clauses returns `0`, and `•FromUTF8`
  gets a list mixing characters and a number.

Both are obvious in a trace and easy to miss by reading the code.

### What carries over from the array design

- **Same viewer, different frames.** `←→` steps through call events, the tree is the
  frame display, and the cursor selects a call.
- **Colour by type:** a stray number in a byte stream stands out.
- **Compact byte display:** control pictures, bracketed by the consuming clause, e.g.
  `⌊␛⌋⌊[⌋⌊A⌋` with clause numbers underneath.
- **Clause coverage:** which of the clauses ever fired. If `e𝕊0` (lone Esc) never
  appears, that case hasn't been tested.

### Large arguments

The tree shows a fixed-size summary of each argument, and selecting a call
opens the full Part 1 array view.

```
Step ⟨3‿1000 num ¯2.1…8.4 ▁▃▅▇▆▃⟩ ●  →  ⟨3‿999 num ¯2.1…8.4 ▁▃▅▇▆▃⟩ ●
├ Step ⟨3‿999 …⟩ ●                    shape 1000→999→998 …
```

- **Shape first.** For recursion, the sequence of shapes is often the whole
  story.
- **Type and range:** `num ¯2.1…8.4`, `char`, `bool`, or `mixed` in a warning
  colour.
- **Inline thumbnail:** a few half-block cells, pooled down to fit.
- **Strings:** length plus start and end, e.g. `"hello wor…ld!" (12k)`.
- **Nested arrays:** outer shape plus an element summary, e.g. `100⥊<3‿3`, or
  `100 nested, shapes vary`.
- **Fingerprint swatch (`●`):** a colour from a hash of the value. Equal values
  get the same colour.
- **Refer back:** show `= 𝕩 of #12` instead of re-printing an identical value.
- **Diff from parent call:** when shapes match, summarise the change
  ("3 cells changed").
- **Two ways to scrub:** in the inspector, `←→` either steps through calls or
  steps through the same argument across calls. The second is Part 1's
  array-over-time view, with frames taken from call events.

**Storage:** BQN arrays are immutable and CBQN reference-counts them, so taps
keep references without copying. Everything referenced stays alive, though, so
keep full values only for the last N events (or pinned ones) and summaries
(shape, type, range, thumbnail, hash) for the rest. Compute summaries when the
tap fires, so dropping a full value later loses nothing the tree needs.

### The catch: BQN won't tell you which clause matched

A wrapper such as `Input _trace` can record arguments and results, but:

1. Recursive `𝕊` calls point at the block itself, not the wrapper, so every
   recursive step after the first is invisible.
2. There's no way to ask which header matched.

Options:

| Approach | Recursion visible | Clause visible | Cost |
|---|---|---|---|
| Manual taps (`T 4‿𝕩` in each clause body) | yes | yes | noisy, must remember to remove |
| Source rewrite (que parses the block and inserts taps) | yes | yes | most work, works on any code |
| Replace `𝕊` with an explicit name so the wrapper sees it | yes | no | small |

| Bytecode injection (postcompile hook in a CBQN fork) | yes | yes | needs the fork; no source changes |

### Preferred: inject taps into the bytecode

A CBQN fork with a postcompile hook can change the bytecode before it runs,
so the taps can be injected without touching the source. This solves both
blind spots:

- **Each clause is its own body.** In the compiler output, a block lists its
  bodies, and each body records where it starts in the bytecode. A multi-clause
  function like `Input` has one body per clause, so a tap at a body's start
  says "clause *n* was tried".
- **Header matching is ordinary instructions.** Header patterns compile to a
  set-header instruction that moves on to the next body when the pattern
  doesn't match. A `?` guard compiles to a predicate instruction. Taps placed
  after these give "clause *n* matched", and the difference between tried and
  matched gives coverage of rejected clauses too.
- **Recursion is covered automatically.** The tap is inside the body, so it
  fires on every call, including calls through `𝕊`.
- **Return values:** tap just before the return instruction to record the
  result.
- **Source spans for free:** the compiler output maps each instruction to a
  source position, so the trace viewer can highlight which clause ran.

Mechanics to check against the fork:

- BQN bytecode has no jumps; control flow happens only at body boundaries. So
  inserting instructions should only need the body start offsets (and the
  instruction → source position table) shifted, not branch targets.
- The tap function is added as a new constant. Each injection pushes it with
  an event record (block id, body id, the argument values), calls it, then
  pops the result so the stack stays balanced.
- Decide what a tap event holds: at least `⟨block, body, kind, 𝕨, 𝕩⟩`, where
  `kind` is tried, matched or returned, plus the return value for returns.

**Suggested path:** start with manual taps to work out the trace viewer UI,
then switch to bytecode injection, which needs no changes to the code being
debugged.

---

## Part 3: Fuzzing

Fuzzing is a separate step that writes a report. The viewer opens that
report, and it doesn't drive the fuzzer. The two share infrastructure: the
bytecode taps that power traces also give the fuzzer its coverage signal.

```
generators ──► run under taps ──► oracle ──► shrink ──► report
                    │                                     │
                    └── coverage (clause tried/matched) ──┤
                        feeds back to choose next input   ▼
                                                 viewer: coverage map,
                                                 failures as traces
```

### Why a separate step

- It can run headless in CI or overnight, and keep its corpus between runs.
- The viewer stays a pure "load events and display them" tool. Fuzz reports,
  call traces and `Que` histories all go through the same path.
- A live mode (the coverage map filling in while the fuzzer runs) is easy to
  add later, because it's the same report updated as it goes.

### Coverage-guided

Tap events (block, body, tried / matched / returned) are the coverage signal.
Keep any input that reaches a combination not seen before, such as a new clause
matched or a new mix of argument types, and mutate from those.

### Generators that suit BQN

Most bugs in array code live at the edges of shape and type:

- **Shapes:** empty axes (`0‿3`), rank 0 vs a 1-element list, unit axes, high rank.
- **Values:** `¯0`, `∞`, very large numbers, `@`, control characters, and
  mixed character/number arrays.
- **Nesting:** ragged nested arrays, and nested arrays with empty elements, which
  exercise fill behaviour.

### Oracles

- **Errors:** the function errored.
- **Properties:** invariants such as "result is all characters" or "shape
  is preserved".
- **Differential:** compare against a reference implementation or a previous
  version.

### Shrinking

A failing `3‿1000` array is useless to look at. Shrink to the smallest shape
and fewest bytes that still fail before the case reaches the report. In BQN
that usually ends up as an empty axis, a rank-0 value, or a 1-element list.

### In the viewer

- **Coverage map:** for each function, clauses × (tried / matched / returned /
  errored), drawn with the Part 1 heatmap. A clause that was never reached
  stands out.
- **Failures as frames:** `←→` steps between shrunk failing cases, and Enter
  opens that case's call trace.

### Example: fuzzing `Input`

The postcompile hook replaces `•term.CharN` with a stub that reads from a byte
buffer. The fuzzer generates byte streams:

- invalid UTF-8;
- escape sequences cut off partway;
- `0` inserted at random points to simulate the multi-byte timing race.

Checks: no errors, everything returned is characters, and every byte is
consumed. Both bugs in Part 2 would show up within a few runs, each with a
shrunk failing case and its trace.

---

## Open questions

1. Is "over time" mainly snapshots taken during execution, or stepping through
   an axis of one static array? (Designing for the first covers the second.)
2. Do histories usually keep the same shape, or grow and shrink?
3. Depend on truecolor terminals, or keep the shade-character version first-class?
