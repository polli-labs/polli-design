// A specimen of the tokens and parts, drawn by an offscreen hosting view in
// both appearances for review. Set POLLI_DESIGN_SPECIMEN to a directory to
// write the PNGs. Offscreen drawing shows no glass; glass is filmed in an app.
// ImageRenderer is not used: on a view this tall it cut wrapped text to one
// line (Xcode 27.2), which NSHostingView does not.

#if os(macOS)
  import AppKit
  import Foundation
  import ImageIO
  import SwiftUI
  import Testing

  @testable import PolliDesign

  @available(macOS 26, *)
  private struct Specimen: View {
    var body: some View {
      VStack(alignment: .leading, spacing: Space.l) {
        section("Palette") {
          HStack(spacing: Space.xs) {
            ForEach(
              [
                ("ground", Palette.ground), ("surface", Palette.surface), ("rail", Palette.rail),
                ("fill", Palette.fill), ("hairline", Palette.hairline), ("ink", Palette.ink),
                ("ink 2", Palette.inkSecondary), ("ink 3", Palette.inkTertiary),
                ("accent", Palette.accent),
              ], id: \.0
            ) { name, color in
              VStack(spacing: Space.xxs) {
                RoundedRectangle(cornerRadius: Radius.s).fill(color)
                  .overlay(RoundedRectangle(cornerRadius: Radius.s).stroke(Palette.hairline))
                  .frame(width: 44, height: 28)
                Text(name).typeface(.caption.weight(.regular)).foregroundStyle(Palette.inkSecondary)
              }
            }
          }
        }
        section("Voices") {
          VStack(alignment: .leading, spacing: Space.s) {
            VoiceRule(.yours) { Text("Keep the rail at 204 points.") }
            VoiceRule(.theirs, origin: "Codex · pasted") { Text("The rail is 204 points wide.") }
            VoiceRule(.open) { Text("Should the rail collapse on Pocket?") }
            HStack(spacing: Space.s) {
              Ring(.yours)
              Ring(.theirs)
              Text("a person's mark · an agent's").typeface(.meta)
                .foregroundStyle(Palette.inkSecondary)
            }
          }
          .typeface(.body)
        }
        section("Type") {
          VStack(alignment: .leading, spacing: Space.xxs) {
            Text("Needs you").typeface(.screenTitle)
            Text("unsure 12").typeface(.figure)
            Text("Link the Multica server in AGENTS.md?").typeface(.ask)
            Text("Rebuild the index").typeface(.objectTitle)
            Text("worm").typeface(.roomTitle)
            Text("Rebuild the index").typeface(.rowTitle)
            Text("A row's text, at body size.").typeface(.body)
            Text("worm · 4 min ago").typeface(.meta).foregroundStyle(Palette.inkSecondary)
            Text("polli://run/worm/7f3a").typeface(.mono).foregroundStyle(Palette.inkSecondary)
          }
          .foregroundStyle(Palette.ink)
        }
        section("Marks") {
          VStack(alignment: .leading, spacing: Space.s) {
            MarkedText(
              Passage(
                path: "AGENTS.md",
                runs: [
                  Run(s: "Verify against what could change the result;"),
                  Run(m: "del", s: "report"), Run(m: "ins", s: "name"),
                  Run(s: "bounded failures separately."),
                ])
            )
            .frame(width: 360, alignment: .leading)
            DotStrip(counts: (0..<48).map { $0 % 5 == 0 ? 0 : $0 % 3 })
            DotMatrix(
              columns: 48, now: 40.5,
              lanes: [.init(counts: (0..<48).map { ($0 * 7) % 9 }, color: Palette.ink)],
              bands: [.init(from: 30, to: 36)],
              marks: [.init(column: 38, filled: true, color: Voice.yours.rule)],
              labels: [.init(column: 0, text: "Monday"), .init(column: 24, text: "Tuesday")],
              accessibilitySummary: "Writes", scrub: .constant(nil)
            )
            .frame(width: 360)
          }
        }
        section("States") {
          VStack(alignment: .leading, spacing: Space.s) {
            EmptyState("Nothing is waiting for you.")
            LoadingState(.rows(count: 2, height: 28)).frame(width: 360)
            ErrorState("carbon hasn't synced since 4:10 pm", action: "Sync Now") {}
              .frame(width: 360)
            PartialState("worm didn't report after 3:10 pm")
            SlowHostState(lastRead: Date().addingTimeInterval(-240), reading: "worm's sessions") {
            } content: {
              Text("3 sessions · 41% GPU").typeface(.body).foregroundStyle(Palette.ink)
            }
            .frame(width: 360)
            HStack(spacing: Space.xs) {
              Button("Decline") {}.buttonStyle(.action)
              Button("Accept") {}.buttonStyle(.primaryAction)
              Count(3)
            }
          }
        }
        section("Exhibits") {
          VStack(alignment: .leading, spacing: Space.m) {
            ReceiptTrack(ExhibitSample.receipts)
            SeamBar("Voice purity", segments: SeamBar.voices(yours: 371, theirs: 38, open: 6))
            SeamBar("Health coverage", segments: SeamBar.coverage(41, of: 47), was: 0.72)
            BeforeAfterFrame(mode: .split) {
              Text("retries = 41").typeface(.mono).foregroundStyle(Palette.inkSecondary)
            } after: {
              Text("retries = 3").typeface(.mono).foregroundStyle(Palette.ink)
            }
            AttentionCard(
              "Should blade have a browser tool?",
              actions: [.init("Install on blade") {}, .init("Keep blade headless") {}],
              provenance: .init(
                "Dream", raised: Date().addingTimeInterval(-240), proof: "polli://dream/7f3a")
            ) { _ in
              ReceiptTrack([ExhibitSample.receipts[0]])
            }
          }
          .frame(width: 400)
        }
      }
      .padding(Space.l)
      .frame(width: 520, alignment: .leading)
      .background(Palette.surface)
    }

    private func section(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
      VStack(alignment: .leading, spacing: Space.xs) {
        SectionLabel(title)
        content()
      }
    }
  }

  @available(macOS 26, *)
  private enum ExhibitSample {
    static let receipts = [
      MetricDelta("Footprint", before: 81_900_000, after: 0, unit: .bytes),
      MetricDelta("Launch", before: 4.0, after: 1.5, unit: .seconds),
    ]
  }

  @available(macOS 26, *)
  @Test(.enabled(if: ProcessInfo.processInfo.environment["POLLI_DESIGN_SPECIMEN"] != nil))
  @MainActor func specimen() throws {
    try draw("specimen") { Specimen() }
  }

  /// Each example document in docs/agent-ui, drawn by `AgentSurfaceView`.
  @available(macOS 26, *)
  @Test(.enabled(if: ProcessInfo.processInfo.environment["POLLI_DESIGN_SPECIMEN"] != nil))
  @MainActor func catalogSpecimen() throws {
    for (name, surface) in try CatalogExamples.all() {
      try draw("agent-ui-\(name)") {
        AgentSurfaceView(surface) { _ in }
          .frame(width: Size.measure)
          .padding(Space.l)
          .background(Palette.ground)
      }
    }
  }

  /// A light and a dark PNG of `view` in POLLI_DESIGN_SPECIMEN.
  @available(macOS 26, *)
  @MainActor private func draw(_ stem: String, _ view: () -> some View) throws {
    let dir = URL(filePath: ProcessInfo.processInfo.environment["POLLI_DESIGN_SPECIMEN"] ?? ".")
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    for (name, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
      let host = NSHostingView(rootView: view())
      host.appearance = NSAppearance(named: appearance)
      host.frame = NSRect(origin: .zero, size: host.fittingSize)
      let window = NSWindow(
        contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
      window.contentView = host
      host.layoutSubtreeIfNeeded()
      let rep = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
      host.cacheDisplay(in: host.bounds, to: rep)
      let image = try #require(rep.cgImage)
      let url = dir.appending(path: "\(stem)-\(name).png")
      let destination = try #require(
        CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
      CGImageDestinationAddImage(destination, image, nil)
      #expect(CGImageDestinationFinalize(destination))
    }
  }
#endif
