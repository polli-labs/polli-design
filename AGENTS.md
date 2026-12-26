# Working on polli-design

Read [README.md](README.md), then [docs/tokens.md](docs/tokens.md). The
design language and its review criteria are
`polli-dev-conventions/references/design-language.md` in the Comb library.

- **No app code.** Nothing here imports or names Comb, Polytop, Desk or
  Pocket types. An app maps its own vocabulary onto these tokens.
  FlightRecorder's closed app/surface telemetry vocabulary is the deliberate exception.
- **One value, one place.** A token's value lives once in `Sources/` and once
  in its table in `docs/tokens.md`; `TokenTableTests` checks they agree. Never
  add a size, space, radius, colour or duration outside the tokens.
- **PolliDesign needs macOS 26.** The package minimum is macOS 14 only so
  FlightRecorder runs there; every public PolliDesign declaration carries
  `@available(macOS 26, *)`. There is no pre-glass fallback.
- **Colours are `Color(light:dark:)`**, not an asset catalog: SwiftPM's native
  build system doesn't compile `.xcassets` (docs/tokens.md says how this was
  measured). SwiftUI resolves them on the main thread; a test that resolves
  one is `@MainActor`.
- **Absent, never zero.** FlightRecorder returns nil, or leaves a field out of
  a receipt, when it can't read a value.
- **An app's departure** from a token or part goes in
  [EXCEPTIONS.md](EXCEPTIONS.md) with its reason, in the same PR as the app
  change. Rare by design.

## Checks

CI runs these on every pull request; run them before you push:

```sh
swift test                                   # macOS, Xcode 26.4 or later
swift format lint --strict --recursive Package.swift Sources Tests
xcodebuild build -scheme PolliDesign-Package -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
python3 -m unittest discover -s tools -p 'test_*.py'
tools/docs-fresh --since origin/main
```

`tools/docs-fresh` fails when a change touches a path a doc covers
([docs/covers.toml](docs/covers.toml)) without touching that doc, or adds a
file no doc covers. If the doc truly needs no change, say why in a commit
message or the pull request body: `Docs-Unchanged: docs/tokens.md: <reason>`.
`tools/docs-fresh --since <ref> --json` prints the schema-1 object shared with
the other Polli repos (`schema`, `ok`, `base`, `commands`, `problems`, `docs`).

CI's Swift job runs on Polli's Mac runner (`vars.POLLI_MAC_RUNNER`). A manual
dispatch with `hosted` runs it on GitHub's `macos-26` with the oldest Xcode at
or above 26.4, which is billed.

## Delivery

One pull request per issue from a branch off `main`, pushed as the Polli
Agent (`with-polli-agent github --repo polli-labs/polli-design -- ...`). Don't
merge your own. Consumers pin a tag; a release is a tag on `main` plus a
GitHub release whose notes say what changed for an app.
