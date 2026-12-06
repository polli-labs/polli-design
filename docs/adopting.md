# Adopting PolliDesign in Comb and Polytop

Both apps pin this package and delete their own copies: Comb's `app/PolliUI`
and the tokens in its `Style.swift`, Polytop's `MatrixMotion`. A screen
changes its look only as far as the shared values force.

**Rename by this table, not by name.** Several names survive with a new
value. Comb's `Space.m` is 12; PolliDesign's `Space.m` is 16. Swapping the
import alone compiles and shifts every layout one step.

## Comb's PolliUI

| PolliUI | PolliDesign | What changes |
|---|---|---|
| `Space.xs` 4 | `Space.xxs` | – |
| `Space.s` 8 | `Space.xs` | – |
| `Space.m` 12 | `Space.s` | – |
| `Space.l` 16 | `Space.m` | – |
| `Space.xl` 24 | `Space.l` | – |
| `Space.xxl` 32 | `Space.xl` | – |
| `Radius.row` 8 | `Radius.m` | 10 |
| `Radius.panel` 12 | `Radius.l` | 14 |
| `Type.label` | `Typeface.caption.weight(.regular)` | – |
| `Type.labelStrong`, `Type.section` | `Typeface.caption` | – |
| `Type.body` | `Typeface.body` | – |
| `Type.bodyStrong` | `Typeface.body.weight(.semibold)`; a row's title is `Typeface.rowTitle` | – |
| `Type.readout` | `Typeface.meta` with `.monospacedDigit()` | 11 → 12 |
| `Type.page`, `Type.pageSmall` | `MarkedText.prose` (`Typeface.body.reading`) | New York 15 → SF 13, line height 1.5 |
| `Type.headline` | `Typeface.figure` | New York → SF |
| `Type.title`, `Type.heading` | `Typeface.objectTitle` | New York 26 or 18 → SF 17 |
| `Type.code` | `Typeface.mono` | 12 → 11.5 |
| `Type.measure` 560 | `Size.measure` | 440 |
| `Type.lineSpacing` 5 | `.typeface(_:)` sets the line height | – |
| `Motion.fold` 260 ms | `Motion.fold` | 220 ms |
| `Motion.press` 140 ms | `Motion.press` | 160 ms |
| `Motion.swap` 120 ms ease-out | `Motion.ease(Motion.quick)` | 160 ms, the shared curve |
| `Motion.arrive`, `Motion.arrival(reduced:)` | `Motion.arrival(reduced:)` | – |
| `Motion.pressScale`, `Motion.rowPressScale` | the same names | – |
| `Ink.person` (green) | `Voice.yours.rule` for a person's mark | green → warm brown |
| `Ink.author(.agent)` | `Voice.theirs.text` | – |
| `Ink.insertWash` | `MarkedText.insertWash` | person green → accent, both at 16% |
| `Ink.rule`, `Ink.lattice` | `Palette.hairline`, the `Hairline` view | – |
| `Ink.kind(_)`, `Ink.dream` | no token | see below |
| `Ring`, `Count`, `Pressable`, `SectionLabel`, `DotStrip`, `DotMatrix`, `MarkedText`, `Passage`, `Run` | the same names | defaults use the palette |

`Count` now takes `typeface:` instead of `font:`. `MarkedText.attributed`'s
`base` is optional: prose runs left without a font take the view's scaled one.

## Polytop's MatrixMotion

| MatrixMotion | PolliDesign | What changes |
|---|---|---|
| `fold` 260 ms | `Motion.fold` | 220 ms |
| `slot` 160 ms | `Motion.ease(Motion.quick)` | – |
| `swap` 120 ms ease-out | `Motion.ease(Motion.quick)` | 160 ms, the shared curve |
| `rescale` 200 ms | `Motion.fold` | 220 ms |
| `arrive` | `Motion.arrival(reduced:)` | – |
| `fold(reduced:)`, `slot(reduced:)` | `Motion.fold(reduced:)` | – |

`GraphPainter` stays in Polytop, where its performance work lives, and reads
its constants from these tokens. Polytop's floating controls that use
`.regularMaterial` (the "Copied" notices, the timeline's notice) become
`.notice(_:)`; that is the language, not a restyle.

## Decisions the move has to make

The North Star retires some things both apps draw today. Each needs a
decision on the move, by the app's lead, and any that stay go in
[EXCEPTIONS.md](../EXCEPTIONS.md):

- **Comb's kind colours** (instructions, skills, knowledge, memory) and
  **Dream's indigo** have no tokens. The North Star tells skills from
  knowledge by shape (circles and squares), not hue.
- **Polytop's load scale** (teal, amber, red on 0–100%) breaks two rules:
  amber is only an open seam, and nothing is red. The North Star's gauges are
  `ink` on `hairline`.
- **Comb's page register** (New York for what someone wrote) becomes SF at a
  reading line height; the North Star has one family.
