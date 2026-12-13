# Exhibits

Four parts that show a state instead of describing it, for Desk, Pocket,
Comb Dream's attention items and Grain. Each takes plain values and draws
them from the tokens in [tokens.md](tokens.md); none names an app type.

Where they come from: PL-1496 redrew a Dream attention item whose four
lines of prose asked one question ("Agents should have to draw a picture"),
and the Desk + Pocket North Star's third rule is "State is drawn, not
described". An exhibit that needs a paragraph beside it is the wrong
exhibit.

| Part | Draws | Use it for |
|---|---|---|
| `ReceiptTrack` of `MetricDelta` | A row per measurement: `81.9 MB → 0 B` over 24-cell stepped before and after precision bars | What a fix, a release or a run changed |
| `SeamBar` | One strip of a whole, its first segment read as a percent, a tick where it stood before | Grain's voice purity, Comb's health coverage, Recall's corpus coverage |
| `BeforeAfterFrame` | Two states of one thing, split or switched | A text, config or UI change |
| `AttentionCard` | The exhibit, one ask, up to three actions, who asked | Any decision a person is asked to make |

## ReceiptTrack and MetricDelta

```swift
ReceiptTrack([
  MetricDelta("Footprint", before: 81_900_000, after: 0, unit: .bytes),
  MetricDelta("Launch", before: 4.0, after: 1.5, unit: .seconds),
])
```

`MetricDelta` is plain Swift. `text` is `81.9 MB → 0 B`; `changeText` is
`−100%`, and nil when `before` is zero, where no ratio exists.

| Unit | Value is | Reads |
|---|---|---|
| `.bytes` | bytes | `0 B`, `999 B`, `1.5 KB`, `81.9 MB`, `2.0 GB`: the Finder's decimal steps |
| `.seconds` | seconds | `0 s`, `130 µs`, `320 ms`, `4.0 s`, `2.5 min`, `1.5 h` |
| `.count` | a whole number | `7`, `1,204` |
| `.percent` | a fraction of one | `94%` |

- The text is the same in every locale, so a column of receipts aligns and
  a receipt pasted into an issue matches the screen.
- Both stepped bars of a row share one 24-cell scale, the longer filling the
  track and the after bar drawn in vermilion `accent`, with right-aligned
  tabular mono `changeText` in neutral `ink`; rows do not share a scale with
  each other.
- A value of zero lights no cells, and the empty track is the statement. A
  value above zero never rounds away: it keeps at least one lit cell
  (`litSegments`; `barWidth` remains available for continuous tracks).
- A value that wasn't measured gets no row. Don't pass zero for it; the
  FlightRecorder rule (absent, never zero) holds here too.

## SeamBar

```swift
SeamBar("Voice purity", segments: SeamBar.voices(yours: 371, theirs: 38, open: 6))
SeamBar("Health coverage", segments: SeamBar.coverage(41, of: 47), was: 0.72)
```

The first segment is the measure. `voices` draws the authorship grammar: a
person's share in `Voice.yours.rule`, an agent's or a paste's in
`Voice.theirs.rule`, open seams in amber that breathes (held still under
Reduce Motion). `coverage` is a gauge: `ink` on `hairline`. Amber stays an
open seam only; what is merely not covered yet is the unlit track.

- `was` is the measure's earlier share. The strip notches a tick there and
  the readout becomes `72% → 87%`, so tightening is seen without a sentence.
- Only a complete strip reads `100%` and only an empty one `0%`: 99.6% is
  `99%`. With nothing to measure the readout is `–`.
- A segment with a count keeps at least 4 pt, taken from the widest
  (`spans`), so six open seams in ten thousand words still show.

## BeforeAfterFrame

```swift
BeforeAfterFrame {
  Text("retries = 41").typeface(.mono).foregroundStyle(Palette.inkSecondary)
} after: {
  Text("retries = 3").typeface(.mono)
}
```

`mode` is `.split` (both, a hairline between) or `.toggle` (one at a time
under a two-part switch). The default is split on Desk and toggle on
Pocket. A toggle opens on `after`, what the primary action would leave, and
its box keeps the size of the larger state so nothing below it moves.
`beforeLabel` and `afterLabel` rename the sides ("Now", "If accepted").

For a change inside running text, `MarkedText` shows it in one passage.
Use this frame when the two states are better seen whole: a config block,
a drawn piece of UI, a route map.

## AttentionCard

```swift
AttentionCard(
  "Should blade have a browser tool?",
  actions: [
    .init("Install on blade") { install() },
    .init("Keep blade headless") { keepHeadless() },
  ],
  provenance: .init("Dream", raised: raised, proof: "polli://dream/7f3a")
) { previewing in
  RouteMap(installed: previewing == 0)  // the app's own drawing
}
```

Top to bottom, separated by `1 px` hairlines inside `Space.l` (24 pt) plate
padding: the exhibit directly on `surface`, the ask in serif `Typeface.ask`,
the actions, and one quiet footer line: a ring for an agent or a dot for a
person, who asked, the live relative age (`Age`) in quiet tabular mono when
`raised` is set, and a proof id right-aligned in mono.

- **The exhibit comes first** and is given the index of the action under
  the pointer, so it can draw what that action would leave. On Pocket there
  is no pointer and it is always nil.
- **One ask**, a question the actions answer. No subtitle, no rationale
  paragraph; the reason is in the exhibit.
- **An action's label names the state it leaves** ("Install on blade",
  "Keep blade headless"), never the absence of the other ("Leave absent").
  The first action is the primary; a card shows at most three and drops the
  rest. They sit in one row where the labels fit and stack full-width
  where they don't.
- The card is a box-free `surface` plate with a 1 px hairline border, radius
  `Radius.s` on Desk and `Radius.m` on Pocket, no shadow and no nested inner
  box around the exhibit.

## Seeing them

`POLLI_DESIGN_SPECIMEN=<dir> swift test --filter specimen` draws all four
in the specimen's "Exhibits" section, in light and dark. Their text and bar
math are tested in `Tests/PolliDesignTests/ExhibitTests.swift`.
