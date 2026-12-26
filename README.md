# polli-design

The Swift package every Polli Apple app draws with: Desk (macOS), Pocket
(iOS and the macOS menu bar) and Polytop. Two libraries:

- **PolliDesign** (macOS 26, iOS 26): the tokens, the instrument parts, the
  glass primitives and the shared states.
- **FlightRecorder** (macOS 14+): release-symbol lookup, process usage and
  bounded local receipts, in the formats comb's and polytop's releases use.

Neither depends on any app. A departure from it in one app is listed in
[EXCEPTIONS.md](EXCEPTIONS.md); there are none yet.

## Use it

Pin a tag:

```swift
.package(url: "https://github.com/polli-labs/polli-design", exact: "0.1.0"),
// a target:
.product(name: "PolliDesign", package: "polli-design"),
.product(name: "FlightRecorder", package: "polli-design"),
```

```swift
import PolliDesign

VStack(alignment: .leading, spacing: Space.xxs) {
  SectionLabel("Runs")
  Text("Rebuild the index").typeface(.rowTitle).foregroundStyle(Palette.ink)
  Text("worm · 4 min ago").typeface(.meta).foregroundStyle(Palette.inkSecondary)
}
.padding(Space.s)
.background(Palette.surface)
.floatingBar {
  Button("Decline") {}
  Button("Accept") {}.buttonStyle(.glassProminent).keyboardShortcut(.defaultAction)
}
```

## What is in PolliDesign

| | |
|---|---|
| Tokens | `Palette`, `Voice`, `Typeface` with `.typeface(_:)`, `Space`, `Radius`, `Size`, `Motion`. Values and the reasons they differ from the North Star are in [docs/tokens.md](docs/tokens.md) |
| Parts | `Ring`, `Count`, `Pressable`, `SectionLabel`, `Hairline`, `DotStrip`, `DotMatrix`, `MarkedText` with `Passage` and `Run`, `VoiceRule` |
| Glass | `GlassCluster`, `.floatingBar { }`, `.notice(_:)`. Glass is for controls only; content stays opaque |
| Controls | `.buttonStyle(.action)` and `.buttonStyle(.primaryAction)` for buttons on content; a disabled one dims to 40% |
| Exhibits | `ReceiptTrack` of `MetricDelta`, `SeamBar`, `BeforeAfterFrame`, `AttentionCard`: a state shown instead of described. [docs/exhibits.md](docs/exhibits.md) |
| Agent UI | `AgentSurface` reads a decision an agent sends as schema-1 JSON (A2UI's grammar, this package's catalog); `AgentSurfaceView` draws it and hands back an `AgentAction`. [docs/agent-ui-catalog.md](docs/agent-ui-catalog.md) |
| States | `EmptyState`, `LoadingState`, `ErrorState`, `PartialState`, `OfflineState`, `SlowHostState`, and `Age` for how long ago |

The design language these implement, with its review criteria, is
`polli-dev-conventions/references/design-language.md` in the Comb library.
[docs/adopting.md](docs/adopting.md) maps Comb's `PolliUI` and Polytop's
`MatrixMotion` onto these names for the move to this package.

## What is in FlightRecorder

`SymbolManifest` reads a release's `symbols.json`; `BinaryImage` gives the
UUID and load address of each loaded image; `ProcessUsage` reads CPU time,
footprint and disk bytes; `RunReceipt`, `RunStart` and `ReceiptLog` write
comb-compatible `runs.jsonl` receipts; `Counter` counts what ran. `SurfaceUsage` and `SurfaceUsageLog` record strictly
allowlisted UI actions in bounded local `surface-usage.jsonl`, off the main
actor, with an `enabled` opt-out. No UI content is accepted. Formats,
units and limits: [docs/flight-recorder.md](docs/flight-recorder.md).

## Build and test

On a Mac with Xcode 26.4 or later:

```sh
swift test
swift format lint --strict --recursive Package.swift Sources Tests
xcodebuild build -scheme PolliDesign-Package -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
tools/docs-fresh --since origin/main
```

`POLLI_DESIGN_SPECIMEN=<dir> swift test --filter specimen` writes a light
and a dark PNG of every token and part, for review. The decision cards use
24 pt padding and hairlines between groups; `--filter catalogSpecimen` renders
the four catalog examples in both appearances.

[AGENTS.md](AGENTS.md) has the rules for changing it.
