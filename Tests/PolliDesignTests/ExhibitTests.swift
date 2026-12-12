// The exhibits' text and bar math, which the views draw unchanged.

import Foundation
import SwiftUI
import Testing

@testable import PolliDesign

@available(macOS 26, *)
@Test func receiptReadsBeforeThenAfter() {
  let footprint = MetricDelta("Footprint", before: 81_900_000, after: 0, unit: .bytes)
  #expect(footprint.text == "81.9 MB → 0 B")
  #expect(footprint.spoken == "Footprint, 81.9 MB to 0 B")
  #expect(footprint.changeText == "−100%")
  let launch = MetricDelta("Launch", before: 4.0, after: 1.5, unit: .seconds)
  #expect(launch.text == "4.0 s → 1.5 s")
  #expect(launch.changeText == "−63%")
}

@available(macOS 26, *)
@Test func bytesStepThroughDecimalUnits() {
  let cases: [(Double, String)] = [
    (0, "0 B"), (999, "999 B"), (999.6, "1.0 KB"), (1_000, "1.0 KB"), (1_540, "1.5 KB"),
    (999_949, "999.9 KB"), (999_960, "1.0 MB"), (81_900_000, "81.9 MB"),
    (2_000_000_000, "2.0 GB"), (20_000_000_000_000, "20.0 TB"), (-1_500, "−1.5 KB"),
  ]
  for (value, text) in cases {
    #expect(MetricDelta.format(value, .bytes) == text)
  }
}

@available(macOS 26, *)
@Test func secondsCountsAndPercents() {
  let seconds: [(Double, String)] = [
    (0, "0 s"), (0.00013, "130 µs"), (0.0139, "14 ms"), (0.32, "320 ms"), (0.9996, "1.0 s"),
    (1.5, "1.5 s"), (4, "4.0 s"),
    (59.96, "1.0 min"), (150, "2.5 min"), (5_400, "1.5 h"),
  ]
  for (value, text) in seconds {
    #expect(MetricDelta.format(value, .seconds) == text)
  }
  #expect(MetricDelta.format(7, .count) == "7")
  #expect(MetricDelta.format(1_204, .count) == "1,204")
  #expect(MetricDelta.format(1_000_000, .count) == "1,000,000")
  #expect(MetricDelta.format(0.94, .percent) == "94%")
  #expect(MetricDelta.format(.nan, .bytes) == "–")
}

@available(macOS 26, *)
@Test func changeIsAbsentFromZero() {
  let grew = MetricDelta("Rows", before: 0, after: 12, unit: .count)
  #expect(grew.change == nil && grew.changeText == nil)
  #expect(MetricDelta("Rows", before: 50, after: 56, unit: .count).changeText == "+12%")
  #expect(MetricDelta("Rows", before: 50, after: 50, unit: .count).changeText == "0%")
}

@available(macOS 26, *)
@Test func barsShareOneScale() {
  let shrank = MetricDelta("Launch", before: 4, after: 1, unit: .seconds).fractions
  #expect(shrank.before == 1 && shrank.after == 0.25)
  let grew = MetricDelta("Rows", before: 5, after: 20, unit: .count).fractions
  #expect(grew.before == 0.25 && grew.after == 1)
  let none = MetricDelta("Rows", before: 0, after: 0, unit: .count).fractions
  #expect(none.before == 0 && none.after == 0)
}

@available(macOS 26, *)
@Test func zeroDrawsNoBarAndASliverStaysVisible() {
  #expect(ReceiptTrack.barWidth(0, in: 300) == 0)
  #expect(ReceiptTrack.barWidth(0.5, in: 300) == 150)
  #expect(ReceiptTrack.barWidth(1, in: 300) == 300)
  #expect(ReceiptTrack.barWidth(0.0001, in: 300) == Space.xxs)
  #expect(ReceiptTrack.barWidth(4, in: 300) == 300)
  #expect(ReceiptTrack.barWidth(0.5, in: 0) == 0)
  #expect(ReceiptTrack.litSegments(0, of: 24) == 0)
  #expect(ReceiptTrack.litSegments(0.0001, of: 24) == 1)
  #expect(ReceiptTrack.litSegments(0.5, of: 24) == 12)
  #expect(ReceiptTrack.litSegments(1, of: 24) == 24)
  #expect(ReceiptTrack.litSegments(2, of: 24) == 24)
}

@available(macOS 26, *)
@Test func seamShareIsTheFirstSegment() {
  let purity = SeamBar.voices(yours: 371, theirs: 38, open: 6)
  #expect(purity.map(\.tone) == [.voice(.yours), .voice(.theirs), .voice(.open)])
  #expect(SeamBar.share(purity) == 371.0 / 415.0)
  #expect(SeamBar.share(SeamBar.coverage(41, of: 47)) == 41.0 / 47.0)
  #expect(SeamBar.share(SeamBar.coverage(0, of: 0)) == nil)
  // More covered than exists is the whole, not more.
  #expect(SeamBar.coverage(9, of: 4).map(\.count) == [4, 0])
  #expect(SeamBar.Segment(-3, .rest).count == 0)
}

@available(macOS 26, *)
@Test func onlyACompleteStripReadsOneHundred() {
  #expect(SeamBar.percent(1) == 100)
  #expect(SeamBar.percent(0.996) == 99)
  #expect(SeamBar.percent(0.002) == 1)
  #expect(SeamBar.percent(0) == 0)
  #expect(SeamBar.readout(371.0 / 415.0) == "89%")
  #expect(SeamBar.readout(0.94, was: 0.88) == "88% → 94%")
  #expect(SeamBar.readout(0.94, was: 0.941) == "94%")
  #expect(SeamBar.readout(nil, was: 0.5) == "–")
}

@available(macOS 26, *)
@Test func seamSpansFillTheStrip() {
  let spans = SeamBar.spans(SeamBar.voices(yours: 90, theirs: 10, open: 0), in: 201)
  #expect(spans.count == 3 && spans[2] == nil)
  #expect(spans[0] == SeamBar.Span(x: 0, width: 180))
  #expect(spans[1] == SeamBar.Span(x: 181, width: 20))

  // A sliver keeps a visible width, taken from the widest segment.
  let thin = SeamBar.spans(SeamBar.voices(yours: 9_990, theirs: 0, open: 1), in: 101)
  #expect(thin[2]?.width == Space.xxs)
  #expect(thin[0].map { abs($0.width - 96) < 1e-6 } == true)
  #expect(thin[2].map { abs($0.x + $0.width - 101) < 1e-6 } == true)

  #expect(SeamBar.spans(SeamBar.coverage(0, of: 0), in: 100) == [nil, nil])
  #expect(SeamBar.spans(SeamBar.coverage(1, of: 2), in: 0) == [nil, nil])
}

@available(macOS 26, *)
@Test func provenanceNamesWhoAskedAndWhen() {
  let now = Date(timeIntervalSince1970: 1_764_950_000)
  let locale = Locale(identifier: "en_US")
  let dream = AttentionCard<EmptyView>.Provenance(
    "Dream", raised: now.addingTimeInterval(-240), proof: "polli://dream/7f3a")
  #expect(dream.line(now: now, locale: locale) == "Dream · 4 min. ago")
  #expect(dream.voice == .theirs)
  #expect(AttentionCard<EmptyView>.Provenance("Shelf lane").line(now: now) == "Shelf lane")
}

@available(macOS 26, *)
@Test @MainActor func cardKeepsAShortActionRow() {
  let card = AttentionCard(
    "Should blade have a browser tool?",
    actions: ["Install on blade", "Keep blade headless", "Later", "Never"].map {
      AttentionCard<EmptyView>.Action($0) {}
    },
    provenance: .init("Dream")
  ) { _ in EmptyView() }
  #expect(card.actions.map(\.label) == ["Install on blade", "Keep blade headless", "Later"])
}

@available(macOS 26, *)
@Test func comparisonTogglesBetweenItsTwoSides() {
  #expect(ComparisonSide.before.toggled == .after)
  #expect(ComparisonSide.after.toggled == .before)
  #expect(ComparisonSide.allCases == [.before, .after])
  #if os(macOS)
    #expect(ComparisonMode.platform == .split)
  #else
    #expect(ComparisonMode.platform == .toggle)
  #endif
}
