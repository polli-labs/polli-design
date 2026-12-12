# Tokens

The values every Polli app draws with, for Desk (macOS 26) and Pocket
(iOS 26). They come from the Desk + Pocket North Star (PL-1556, its
`TOKENS.md` of 2026-12-05), which merged the Shelf palette (PL-1493), the
Library marks (PL-1146) and Grain's three states (PL-1550).

This file is the table of record. `Tests/PolliDesignTests/TokenTableTests.swift`
reads every table below that has a Swift column and checks the value the
package ships, colours resolved in both appearances. Change a value here and
in the source together.

## Three rules

1. **One authorship grammar everywhere.** A warm solid rule means a person set
   it. A cool dashed rule with an origin label means an agent or a paste did.
   Amber that breathes means the boundary is open. Grain made it for text;
   Desk and Pocket use it for marks, proposals and routes too.
2. **Amber is only an open seam.** Never a warning, a badge or a selection.
   Needs-you and primary actions use Atelier vermilion (`Palette.accent`).
3. **State is drawn, not described.** A decision carries a picture that
   previews its primary action; a host that is asleep is dimmed, not flagged.

## Colour

OKLCH is the source; the sRGB value is derived from it and is what ships.

| Token | Swift | Light OKLCH | Light | Dark OKLCH | Dark | Use |
|---|---|---|---|---|---|---|
| `--ground` | `Palette.ground` | `95.2% .009 85` | `#f2efe9` | `14.5% .002 286` | `#0a0a0b` | Detail panes, inspector, Pocket's page (Day paper / Night obsidian) |
| `--surface` | `Palette.surface` | `97.3% .007 88` | `#f8f6f1` | `19.1% .003 286` | `#141416` | Window content, architectural plates and cards |
| `--rail` | `Palette.rail` | `92.5% .012 85` | `#eae6dd` | `17.8% .003 286` | `#111113` | Desk's rail tint, under the system sidebar material |
| `--fill` | `Palette.fill` | `92.8% .012 86` | `#ebe7de` | `22.2% .005 301` | `#1c1b1e` | Selected row, chips, tonal surfaces |
| `--line` | `Palette.hairline` | `88.6% .015 85` | `#ded9ce` | `25.2% .004 84` | `#232220` | Every divider and plate edge; unlit dots and meter ticks |
| `--ink` | `Palette.ink` | `20.9% .004 286` | `#18181a` | `94.2% .010 85` | `#efece5` | Text, lit dots, active run bars, gauges |
| `--ink-2` | `Palette.inkSecondary` | `45.3% .009 84` | `#58554f` | `68.5% .014 85` | `#9e998f` | Metadata, captions |
| `--ink-3` | `Palette.inkTertiary` | `62.6% .014 85` | `#8c877d` | `49.8% .011 85` | `#66625b` | Cluster labels, unread outlines, quiet gutters; never body text |
| `--accent` | `Palette.accent` | `54.2% .158 31` | `#bf3f2a` | `63.8% .168 30` | `#e05842` | The primary action, the needs-you count, high-conviction markers (vermilion) |
| `--on-accent` | `Palette.onAccent` | `97.3% .007 88` | `#f8f6f1` | `14.5% .002 286` | `#0a0a0b` | Text on accent |

### Authorship

| Token | Swift | Light OKLCH | Light | Dark OKLCH | Dark | Drawn as |
|---|---|---|---|---|---|---|
| `--ink` | `Voice.yours.text` | `20.9% .004 286` | `#18181a` | `94.2% .010 85` | `#efece5` | Full ink |
| `--yours` | `Voice.yours.rule` | `35.1% .039 60` | `#4a3626` | `80% .040 60` | `#d2b8a5` | A 1 pt solid rule at the leading edge; a person's flag dot; pressed mark pills |
| `--theirs` | `Voice.theirs.text` | `54% .030 252` | `#627080` | `68% .030 252` | `#8b9aab` | Cool text, indented 10 pt, its origin label above |
| `--theirs-line` | `Voice.theirs.rule` | `79.7% .019 251` | `#b4bec9` | `45% .020 251` | `#4d5660` | A 1 pt dashed rule (dash 2, gap 2); an agent's flag is a 1.5 pt ring in `Voice.theirs.text` |
| `--open` | `Voice.open.text` | `45.7% .016 71` | `#5d564e` | `78% .015 71` | `#beb6ad` | Neutral ink |
| `--amber` | `Voice.open.rule` | `71.1% .140 70` | `#d9902a` | `76% .130 72` | `#e4a249` | A 3 pt band, opacity 0.45 to 1 on `Motion.breathe`; knots in the archive |

`VoiceRule` draws all three; `Ring(_ voice:)` draws a voice's flag. In a
terminal the gutter glyphs are `│` in `Voice.yours.rule`, `╎` in
`Voice.theirs.text` and `≈` in `Voice.open.rule` (`Voice.glyph`).

### Semantic state

| State | Colour | Drawn as |
|---|---|---|
| Run active | `ink` | A solid dot; a solid bar that runs to the now line |
| Run done | `fill` / `inkSecondary` | A hollow dot; a filled bar |
| Waiting on you | `accent` | An accent dot, an outlined bar. Only when the reader can tell a request from an idle turn (PL-1363) |
| Needs you | `accent` | The count pill; the ask line in a Library row |
| Host asleep | row at 40% opacity | Its last-seen age replaces the OS line. No colour |
| Allowance | `ink` on `hairline` | The bar is what is left; a 1 pt tick marks where pace expects it |
| Read heat | `ink` mixed into `fill`, 8% to 88% | 14-day half-life of reads; node radius `8 + 20·heat` |
| Unread 30 days | `inkTertiary`, dashed outline | A hollow node, radius 7 |
| Recency fade | text opacity `0.5 ^ (age / half-life)` | Never below 0.5; never hides a row |
| Trusted poster | `accent` | A 2 pt ring, 2 pt off the avatar |
| An insertion | `accent` at 16% under `ink` | `MarkedText`: it previews what the primary action does |
| A deletion | `inkSecondary`, struck through | `MarkedText` |

## Type

One family, SF Pro. SF Mono only for URIs, hashes, times and the three gutter
glyphs. A number that changes or aligns uses `.monospacedDigit()`. Desk sizes
apply on macOS, Pocket sizes on iOS, where Dynamic Type scales them from the
text style named. Line height is 1.4 for UI text and 1.5 for a saved post or
an exhibit (`Typeface.reading`). Sentence case; no uppercase except the six
cluster names in the constellation.

| Swift | Desk pt | Pocket pt | Desk weight | Pocket weight | Scales with | Use |
|---|---|---|---|---|---|---|
| `Typeface.screenTitle` | 30 | 30 | bold | bold | largeTitle | "Needs you" (Pocket only) |
| `Typeface.figure` | 22 | 22 | semibold | semibold | title | The one big number in a pane (Desk only) |
| `Typeface.ask` | 18 | 21 | medium | medium | title3 | A decision's question (editorial serif); balanced wrap |
| `Typeface.objectTitle` | 17 | 17 | semibold | semibold | title2 | Run and item titles (Desk only) |
| `Typeface.roomTitle` | 14 | 14 | semibold | semibold | headline | The toolbar title, a host name (Desk only) |
| `Typeface.body` | 13 | 15 | regular | regular | body | Rows, text |
| `Typeface.rowTitle` | 13 | 15 | medium | medium | body | A row's title |
| `Typeface.meta` | 12 | 13 | regular | regular | footnote | A row's second line, facts |
| `Typeface.caption` | 11 | 13 | semibold | semibold | footnote | Section labels; origin labels at regular |
| `Typeface.mono` | 11.5 | 13 | regular | regular | callout | `polli://` pills, proof ids, times |
| `Typeface.action` | 13 | 16 | medium | semibold | callout | Buttons |

## Space, radius and sizes

| Swift | pt | Use |
|---|---|---|
| `Space.xxs` | 4 | Title to subtitle |
| `Space.xs` | 8 | Between chips; dense row padding |
| `Space.s` | 12 | Row padding; text inset from any edge |
| `Space.m` | 16 | Card padding; Pocket's page margin |
| `Space.l` | 24 | Pane padding; between groups |
| `Space.xl` | 32 | Between sections |
| `Radius.xs` | 4 | Thumbnails, run bars |
| `Radius.s` | 6 | Rail rows, Desk buttons |
| `Radius.m` | 10 | List rows, exhibit boxes |
| `Radius.l` | 14 | Desk cards, sheets, Pocket buttons and pin tiles |
| `Radius.xl` | 22 | Pocket cards |
| `Size.rail` | 204 | Desk's rail |
| `Size.toolbar` | 52 | Desk's toolbar |
| `Size.control` | 28 | A Desk button |
| `Size.field` | 30 | A Desk field or pill: the jump bar, the URI pill |
| `Size.pocketButton` | 48 | A Pocket button |
| `Size.pocketDock` | 50 | Pocket's dock |
| `Size.touchTarget` | 44 | The smallest touch target |
| `Size.measure` | 480 | The widest line of reading text with generous plate margins |

- Nested shapes are concentric: use `ConcentricRectangle` or
  `.rect(corners: .concentric)` inside a container shape, not a second literal.
- The hairline is 1 px in `Palette.hairline`, `1 / displayScale` pt
  (`Hairline`). A card's edge is the hairline alone; Desk cards have no
  shadow. Shadows exist only on Pocket's dock, the Jump sheet and a shelf
  page preview.

## Motion

| Swift | Value | Use |
|---|---|---|
| `Motion.curve` | 0.23, 1, 0.32, 1 | Every transition: `cubic-bezier(.23, 1, .32, 1)` |
| `Motion.quick` | 0.16 | Press, hover, toggle, the Jump sheet (seconds) |
| `Motion.base` | 0.22 | Room change, seam recolour, fold, proof row (seconds) |
| `Motion.surface` | 0.42 | Desk stepping back as Pocket comes forward (seconds) |
| `Motion.breathe` | 2.4 | One cycle of an open seam, ease-in-out, repeating (seconds) |
| `Motion.rippleStagger` | 0.016 | Between neighbours in a ripple: knots closing, dots filling, nodes retiring (seconds) |
| `Motion.rippleEach` | 0.4 | Each item of a ripple (seconds) |
| `Motion.rippleLimit` | 0.7 | A whole ripple ends under this (seconds) |
| `Motion.roll` | 0.6 | A count rolling to its value, ease-out, `.numericText()` (seconds) |
| `Motion.pressScale` | 0.97 | A press |
| `Motion.rowPressScale` | 0.985 | A full-width row's press |

- Nothing bounces. A fold animates height and opacity together; text never
  stretches. A key press never starts an animation.
- Reduce Motion: an open seam holds at full opacity, a ripple and a roll
  apply at once, and everything else becomes opacity only
  (`Motion.fold(reduced:)`, `Motion.rolling(reduced:)`,
  `Motion.rippleDelay(_:reduced:)`, `Motion.arrival(reduced:)`).

## Material

| Surface | Treatment |
|---|---|
| Desk's rail | The system sidebar from `NavigationSplitView`, tinted `Palette.rail`. No custom glass |
| Desk's toolbar, panes, cards | Opaque `Palette.surface` or `Palette.ground`. Content is never glass |
| The Jump sheet | Opaque `Palette.surface`, the one large shadow |
| A pane's floating controls | `.floatingBar { }`: one `GlassCluster` at the bottom centre; buttons are `.glass`, the one primary `.glassProminent` |
| Pocket's dock | The same cluster: `.glassEffect(.regular, in: .capsule)` inside one `GlassEffectContainer` |
| A moment of state | `.notice("Copied")`: a glass capsule that rises from the bottom edge |
| Pocket's cards | Opaque `Palette.surface` with a hairline. Glass floats over content; it is never the content |

## Where this package departs from the North Star's TOKENS.md

Each of these was decided in this package; none changes a value.

- **Colours are dynamic Swift colours, not an asset catalog.** SwiftPM's
  native build system (the default before Swift 6.4, and what an Xcode 26
  floor build uses) copies an `.xcassets` folder without compiling it, so
  `Color("ground", bundle: .module)` is nil there; only the newer swift-build
  engine compiles it. Measured 2026-12-05 on mba with Xcode 27.2:
  `swift test` resolved both appearances, `swift test --build-system native`
  returned nil for both. `Color(light:dark:)` behaves the same under every
  build system and in every Xcode, and the tests resolve it in both
  appearances.
- **Names.** `PolliDesign.Color` would shadow SwiftUI's `Color` in every file
  that imports both, and `Font.body` and `Font.caption` already exist, so the
  namespaces are `Palette` and `Typeface`. `--line` is `Palette.hairline`;
  `.open.band` is `Voice.open.rule`, so all three voices share one property.
- **Weight 550** for a row title has no SwiftUI weight; `Typeface.rowTitle`
  uses medium (500).
- **A size marked "–"** (not used on that platform) takes the other
  platform's size, so every token resolves everywhere.
- **Measure 440 pt.** TOKENS.md sets none. Comb's 560 was set for 15 pt New
  York; at 13 pt SF it runs about 90 characters. Polytop's 440 keeps about 70.
- **Added from PolliUI:** `Motion.rowPressScale` (0.985), the insertion wash
  (accent at 16%), and `Motion.fold`, `Motion.press` and `Motion.arrival` as
  the animations built from the durations above.
