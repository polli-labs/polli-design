// Small instrument parts shared by every Polli app.

import SwiftUI

/// Who is involved, in one vocabulary across apps: a hollow ring is an agent
/// asking or delegated, a solid dot is a person's act.
@available(macOS 26, *)
public struct Ring: View {
  var filled: Bool
  var color: Color
  var size: CGFloat

  public init(filled: Bool = false, color: Color = Palette.inkSecondary, size: CGFloat = 8) {
    self.filled = filled
    self.color = color
    self.size = size
  }

  /// A person's flag is a solid dot in their rule colour; an agent's is a
  /// 1.5 pt ring in its text colour.
  public init(_ voice: Voice, size: CGFloat = 8) {
    self.init(
      filled: voice != .theirs, color: voice == .theirs ? voice.text : voice.rule, size: size)
  }

  public var body: some View {
    Circle()
      .strokeBorder(color, lineWidth: filled ? 0 : 1.5)
      .background(Circle().fill(filled ? color : .clear))
      .frame(width: size, height: size)
  }
}

/// Every pressable thing answers a press at once.
@available(macOS 26, *)
public struct Pressable: ButtonStyle {
  var row: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced

  public init(row: Bool = false) { self.row = row }

  public func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(
        configuration.isPressed && !reduced ? (row ? Motion.rowPressScale : Motion.pressScale) : 1
      )
      .animation(Motion.press, value: configuration.isPressed)
  }
}

/// A count that changes rolls to its new value, in tabular figures.
@available(macOS 26, *)
public struct Count: View {
  var value: Int
  var face: Typeface
  @Environment(\.accessibilityReduceMotion) private var reduced

  public init(_ value: Int, typeface: Typeface = .meta) {
    self.value = value
    self.face = typeface
  }

  public var body: some View {
    Text("\(value)")
      .typeface(face)
      .monospacedDigit()
      .contentTransition(.numericText(value: Double(value)))
      .animation(Motion.rolling(reduced: reduced), value: value)
  }
}

/// A section's name, above its rows.
@available(macOS 26, *)
public struct SectionLabel: View {
  var text: String

  public init(_ text: String) { self.text = text }

  public var body: some View {
    Text(text)
      .typeface(.caption)
      .foregroundStyle(Palette.inkSecondary)
      .accessibilityAddTraits(.isHeader)
  }
}

/// A one-pixel rule in `hairline`, horizontal or vertical.
@available(macOS 26, *)
public struct Hairline: View {
  var axis: Axis
  @Environment(\.displayScale) private var scale

  public init(_ axis: Axis = .horizontal) { self.axis = axis }

  public var body: some View {
    Rectangle()
      .fill(Palette.hairline)
      .frame(
        width: axis == .vertical ? 1 / scale : nil, height: axis == .horizontal ? 1 / scale : nil
      )
      .accessibilityHidden(true)
  }
}

/// A day or a night as dots: one column a step of time, lit where something
/// happened. Unlit dots are `hairline`.
@available(macOS 26, *)
public struct DotStrip: View {
  var counts: [Int]
  var color: Color
  var pitch: CGFloat

  public init(counts: [Int], color: Color = Palette.ink, pitch: CGFloat = 4) {
    self.counts = counts
    self.color = color
    self.pitch = pitch
  }

  public var body: some View {
    Canvas { ctx, size in
      for (i, n) in counts.enumerated() {
        let rect = CGRect(
          x: CGFloat(i) * pitch, y: (size.height - 2.6) / 2, width: 2.6, height: 2.6)
        ctx.fill(Path(ellipseIn: rect), with: .color(n > 0 ? color : Palette.hairline))
      }
    }
    .frame(width: CGFloat(counts.count) * pitch, height: 8)
    .accessibilityHidden(true)
  }
}

/// Text or a mark behind the leading rule of its voice: a warm solid rule for
/// a person, a cool dashed rule with an origin label for an agent or a paste,
/// an amber band that breathes for an open seam.
@available(macOS 26, *)
public struct VoiceRule<Content: View>: View {
  var voice: Voice
  var origin: String?
  var content: Content
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var dim = false

  /// `origin` names where an agent's or a paste's text came from; a person's
  /// and an open seam's take none.
  public init(_ voice: Voice, origin: String? = nil, @ViewBuilder content: () -> Content) {
    self.voice = voice
    self.origin = voice == .theirs ? origin : nil
    self.content = content()
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: Space.xxs) {
      if let origin {
        Text(origin).typeface(Typeface.caption.weight(.regular))
      }
      content
    }
    .foregroundStyle(voice.text)
    .padding(.leading, Space.s)
    .overlay(alignment: .leading) { rule }
    .padding(.leading, voice == .theirs ? 10 : 0)
  }

  private var rule: some View {
    Canvas { ctx, size in
      var path = Path()
      let x = voice.ruleWidth / 2
      path.move(to: CGPoint(x: x, y: 2))
      path.addLine(to: CGPoint(x: x, y: max(size.height - 2, 2)))
      ctx.stroke(
        path, with: .color(voice.rule),
        style: StrokeStyle(lineWidth: voice.ruleWidth, dash: voice.dash))
    }
    .frame(width: voice.ruleWidth)
    .opacity(voice == .open && dim && !reduced ? 0.45 : 1)
    .onAppear { breathe(reduced) }
    .onChange(of: reduced) { _, now in breathe(now) }
    .accessibilityHidden(true)
  }

  private func breathe(_ reduced: Bool) {
    guard voice == .open else { return }
    if reduced {
      var still = Transaction()
      still.disablesAnimations = true
      withTransaction(still) { dim = false }
    } else {
      withAnimation(Motion.breathing) { dim = true }
    }
  }
}
