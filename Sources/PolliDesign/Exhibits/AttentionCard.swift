// A decision, state first: the picture of what is being decided, one ask,
// a short row of actions, and where the ask came from. No paragraph explains
// the picture; if it needs one, the picture is wrong.

import SwiftUI

@available(macOS 26, *)
public struct AttentionCard<Exhibit: View>: View {
  /// One choice. Its label names the state it leaves the world in ("Install
  /// on blade", "Keep blade headless"), never the absence of the other.
  public struct Action {
    public var label: String
    public var perform: @MainActor () -> Void

    public init(_ label: String, perform: @escaping @MainActor () -> Void) {
      self.label = label
      self.perform = perform
    }
  }

  /// Who is asking and what backs it, as a footnote.
  public struct Provenance: Hashable, Sendable {
    /// Who or what raised it: "Dream", "Shelf lane".
    public var origin: String
    /// A person's flag is a solid dot, an agent's a ring.
    public var voice: Voice
    public var raised: Date?
    /// An id or URI that proves it, set in mono.
    public var proof: String?

    public init(_ origin: String, voice: Voice = .theirs, raised: Date? = nil, proof: String? = nil)
    {
      self.origin = origin
      self.voice = voice
      self.raised = raised
      self.proof = proof
    }

    /// "Dream · 4 min ago"
    public func line(now: Date = .now, locale: Locale = .autoupdatingCurrent) -> String {
      guard let raised else { return origin }
      return "\(origin) · \(Age.text(since: raised, now: now, locale: locale))"
    }
  }

  /// A card offers at most this many actions; the first is the primary.
  nonisolated public static var actionLimit: Int { 3 }

  var ask: String
  var actions: [Action]
  var provenance: Provenance
  var exhibit: (Int?) -> Exhibit
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var previewing: Int?

  /// `exhibit` draws the state. It is given the index of the action under
  /// the pointer, or nil, so it can show what that action would leave.
  public init(
    _ ask: String, actions: [Action], provenance: Provenance,
    @ViewBuilder exhibit: @escaping (_ previewing: Int?) -> Exhibit
  ) {
    self.ask = ask
    self.actions = Array(actions.prefix(Self.actionLimit))
    self.provenance = provenance
    self.exhibit = exhibit
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: Space.l) {
      exhibit(previewing)
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(Motion.fold(reduced: reduced), value: previewing)
      Hairline()
      VStack(alignment: .leading, spacing: Space.m) {
        Text(ask)
          .typeface(.ask)
          .foregroundStyle(Palette.ink)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityAddTraits(.isHeader)
        ActionRow(
          actions.map { ActionRow.Item($0.label, perform: $0.perform) },
          hover: { index, inside in
            if inside { previewing = index } else if previewing == index { previewing = nil }
          })
      }
      VStack(alignment: .leading, spacing: Space.s) {
        Hairline()
        ProvenanceLine(
          origin: provenance.origin, voice: provenance.voice, raised: provenance.raised,
          proof: provenance.proof
        ) {
          provenance.line(now: $0)
        }
      }
    }
    .modifier(CardChrome())
  }
}

/// The architectural plate around a decision: `surface` with a crisp 1px
/// hairline, generous 24pt padding, no nested box, no shadow.
@available(macOS 26, *)
struct CardChrome: ViewModifier {
  @Environment(\.displayScale) private var scale

  #if os(macOS)
    nonisolated static var radius: CGFloat { Radius.l }
  #else
    nonisolated static var radius: CGFloat { Radius.xl }
  #endif

  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
    content
      .padding(Space.l)
      .background(Palette.surface, in: shape)
      .overlay(shape.strokeBorder(Palette.hairline, lineWidth: 1 / scale))
  }
}

/// A decision's answers: one row where the labels fit, otherwise full width
/// and one per line. The first is the primary.
@available(macOS 26, *)
struct ActionRow: View {
  struct Item {
    var label: String
    var enabled: Bool
    var perform: @MainActor () -> Void

    init(_ label: String, enabled: Bool = true, perform: @escaping @MainActor () -> Void) {
      self.label = label
      self.enabled = enabled
      self.perform = perform
    }
  }

  var items: [Item]
  var hover: ((Int, Bool) -> Void)?

  init(_ items: [Item], hover: ((Int, Bool) -> Void)? = nil) {
    self.items = items
    self.hover = hover
  }

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: Space.xs) { buttons(wide: false) }
      VStack(spacing: Space.xs) { buttons(wide: true) }
    }
  }

  private func buttons(wide: Bool) -> some View {
    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
      Button(action: item.perform) {
        Text(verbatim: item.label).frame(maxWidth: wide ? .infinity : nil)
      }
      .buttonStyle(ActionButtonStyle(primary: index == 0))
      .disabled(!item.enabled)
      .onHover { inside in hover?(index, inside) }
    }
  }
}

/// A decision's quiet footer: voice marker, origin, live relative age when
/// raised, and proof id right-aligned in mono.
@available(macOS 26, *)
struct ProvenanceLine: View {
  var origin: String
  var voice: Voice
  var raised: Date?
  var proof: String?
  /// "Dream · 4 min ago" at a given now, surfaced in tooltip and accessibility.
  var line: (Date) -> String

  var body: some View {
    TimelineView(.periodic(from: .now, by: 60)) { context in
      let detail = line(context.date)
      HStack(spacing: Space.xs) {
        Ring(voice, size: 7)
        Text(verbatim: origin)
          .typeface(.meta)
          .foregroundStyle(Palette.inkSecondary)
        if let raised {
          Text(verbatim: "·")
            .typeface(.meta)
            .foregroundStyle(Palette.inkTertiary)
          Text(verbatim: Age.text(since: raised, now: context.date))
            .typeface(.mono)
            .monospacedDigit()
            .foregroundStyle(Palette.inkTertiary)
        }
        Spacer(minLength: Space.s)
        if let proof {
          Text(verbatim: proof)
            .typeface(.mono)
            .foregroundStyle(Palette.inkTertiary)
            .truncationMode(.middle)
        }
      }
      .lineLimit(1)
      .help(detail)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(proof.map { "\(detail), \($0)" } ?? detail)
    }
  }
}
