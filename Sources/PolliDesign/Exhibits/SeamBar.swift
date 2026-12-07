// How much of a whole is settled, as one strip: Grain's voice purity, Comb's
// health coverage, Recall's corpus coverage. The first segment is the
// measure; a tick marks where it stood before, so tightening is seen.

import SwiftUI

@available(macOS 26, *)
public struct SeamBar: View {
  public enum Tone: Hashable, Sendable {
    /// Text or marks in a voice. An open seam is amber and breathes.
    case voice(Voice)
    /// Covered, checked or indexed: ink, as every gauge is.
    case covered
    /// What is left: the unlit track.
    case rest

    var color: Color {
      switch self {
      case .voice(.yours): Voice.yours.rule
      case .voice(.theirs): Voice.theirs.rule
      case .voice(.open): Voice.open.rule
      case .covered: Palette.ink
      case .rest: Palette.hairline
      }
    }
  }

  public struct Segment: Hashable, Sendable {
    public var count: Int
    public var tone: Tone

    public init(_ count: Int, _ tone: Tone) {
      self.count = max(count, 0)
      self.tone = tone
    }
  }

  /// A segment's place in the strip.
  public struct Span: Hashable, Sendable {
    public var x: CGFloat
    public var width: CGFloat
  }

  var label: String
  var segments: [Segment]
  var was: Double?
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var dim = false

  /// `was` is the first segment's earlier share, 0 to 1; the strip draws a
  /// tick there and the readout becomes `88% → 94%`.
  public init(_ label: String, segments: [Segment], was: Double? = nil) {
    self.label = label
    self.segments = segments
    self.was = was.map { min(max($0, 0), 1) }
  }

  /// Purity: what a person wrote, what came from an agent or a paste, and
  /// the seams still open.
  nonisolated public static func voices(yours: Int, theirs: Int, open: Int) -> [Segment] {
    [
      Segment(yours, .voice(.yours)), Segment(theirs, .voice(.theirs)),
      Segment(open, .voice(.open)),
    ]
  }

  /// Coverage: `covered` of `total`.
  nonisolated public static func coverage(_ covered: Int, of total: Int) -> [Segment] {
    let covered = min(max(covered, 0), max(total, 0))
    return [Segment(covered, .covered), Segment(max(total, 0) - covered, .rest)]
  }

  /// The first segment's share of the whole; nil when there is nothing to
  /// measure.
  nonisolated public static func share(_ segments: [Segment]) -> Double? {
    let total = segments.reduce(0) { $0 + $1.count }
    guard total > 0, let lead = segments.first else { return nil }
    return Double(lead.count) / Double(total)
  }

  /// A share as a whole percent. Only a complete strip reads 100% and only
  /// an empty one 0%: 99.6% is `99%`, 0.2% is `1%`.
  nonisolated public static func percent(_ share: Double) -> Int {
    if share >= 1 { return 100 }
    if share <= 0 { return 0 }
    return min(max(Int((share * 100).rounded()), 1), 99)
  }

  /// `94%`, or `88% → 94%` when it moved; `–` with nothing to measure.
  nonisolated public static func readout(_ share: Double?, was: Double? = nil) -> String {
    guard let share else { return "–" }
    let now = percent(share)
    guard let was, percent(was) != now else { return "\(now)%" }
    return "\(percent(was))% → \(now)%"
  }

  /// Where each segment sits in `width`, in order, `gap` apart. A segment
  /// with a count keeps at least `Space.xxs`, taken from the widest; a
  /// segment of zero has no span.
  nonisolated public static func spans(
    _ segments: [Segment], in width: CGFloat, gap: CGFloat = 1
  ) -> [Span?] {
    let total = segments.reduce(0) { $0 + $1.count }
    let drawn = segments.filter { $0.count > 0 }.count
    let room = width - gap * CGFloat(max(drawn - 1, 0))
    guard total > 0, room > 0 else { return segments.map { _ in nil } }
    let least = min(Space.xxs, room / CGFloat(drawn))
    var widths = segments.map { segment -> CGFloat in
      segment.count > 0 ? max(room * CGFloat(segment.count) / CGFloat(total), least) : 0
    }
    if let widest = widths.indices.max(by: { widths[$0] < widths[$1] }) {
      widths[widest] -= widths.reduce(0, +) - room
    }
    var x: CGFloat = 0
    return widths.map { w in
      guard w > 0 else { return nil }
      defer { x += w + gap }
      return Span(x: x, width: w)
    }
  }

  private var breathes: Bool { segments.contains { $0.tone == .voice(.open) && $0.count > 0 } }

  public var body: some View {
    let share = Self.share(segments)
    VStack(alignment: .leading, spacing: Space.xxs) {
      HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
        Text(label)
          .foregroundStyle(Palette.inkSecondary)
          .frame(maxWidth: .infinity, alignment: .leading)
        Text(Self.readout(share, was: was))
          .monospacedDigit()
          .foregroundStyle(Palette.ink)
          .contentTransition(.numericText())
      }
      .typeface(.meta)
      .lineLimit(1)
      GeometryReader { geometry in
        let spans = Self.spans(segments, in: geometry.size.width)
        ZStack(alignment: .leading) {
          Capsule().fill(Palette.hairline).frame(height: Space.xs)
          ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
            if let span = spans[index] {
              RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                .fill(segment.tone.color)
                .frame(width: span.width, height: Space.xs)
                .offset(x: span.x)
                .opacity(segment.tone == .voice(.open) && dim && !reduced ? 0.45 : 1)
            }
          }
          if let was, share != nil {
            // A notch in the strip with a tick through it, so the mark reads
            // on ink and on the unlit track alike.
            let x = min(was * geometry.size.width, geometry.size.width - 1)
            Rectangle().fill(Palette.surface).frame(width: 3, height: Space.xs).offset(x: x - 1)
            Rectangle().fill(Palette.inkSecondary).frame(width: 1, height: Space.s).offset(x: x)
          }
        }
        .frame(height: Space.s)
      }
      .frame(height: Space.s)
      .animation(Motion.fold(reduced: reduced), value: segments)
    }
    .onAppear { breathe() }
    .onChange(of: reduced) { breathe() }
    .onChange(of: breathes) { breathe() }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
    .accessibilityValue(Self.readout(share, was: was).replacingOccurrences(of: "→", with: "to"))
  }

  /// An open seam breathes; Reduce Motion holds it at full opacity.
  private func breathe() {
    if breathes && !reduced {
      withAnimation(Motion.breathing) { dim = true }
    } else {
      var still = Transaction()
      still.disablesAnimations = true
      withTransaction(still) { dim = false }
    }
  }
}
