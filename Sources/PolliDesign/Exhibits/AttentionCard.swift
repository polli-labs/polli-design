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
  @Environment(\.displayScale) private var scale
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

  private func buttons(wide: Bool) -> some View {
    ForEach(Array(actions.enumerated()), id: \.offset) { index, action in
      Button(action: action.perform) {
        Text(action.label).frame(maxWidth: wide ? .infinity : nil)
      }
      .buttonStyle(ActionButtonStyle(primary: index == 0))
      .onHover { inside in
        if inside { previewing = index } else if previewing == index { previewing = nil }
      }
    }
  }

  #if os(macOS)
    nonisolated static var radius: CGFloat { Radius.l }
  #else
    nonisolated static var radius: CGFloat { Radius.xl }
  #endif

  public var body: some View {
    let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
    VStack(alignment: .leading, spacing: Space.s) {
      exhibit(previewing)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Space.s)
        .background(
          Palette.ground, in: RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
        )
        .animation(Motion.fold(reduced: reduced), value: previewing)
      Text(ask)
        .typeface(.ask)
        .foregroundStyle(Palette.ink)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
      // One row where the labels fit; otherwise full-width, one per line.
      ViewThatFits(in: .horizontal) {
        HStack(spacing: Space.xs) { buttons(wide: false) }
        VStack(spacing: Space.xs) { buttons(wide: true) }
      }
      HStack(spacing: Space.xs) {
        Ring(provenance.voice, size: 7)
        TimelineView(.periodic(from: .now, by: 30)) { context in
          Text(provenance.line(now: context.date))
            .typeface(.meta)
            .foregroundStyle(Palette.inkSecondary)
        }
        if let proof = provenance.proof {
          Text(proof)
            .typeface(.mono)
            .foregroundStyle(Palette.inkTertiary)
            .truncationMode(.middle)
        }
      }
      .lineLimit(1)
      .accessibilityElement(children: .combine)
    }
    .padding(Space.m)
    .background(Palette.surface, in: shape)
    .overlay(shape.strokeBorder(Palette.hairline, lineWidth: 1 / scale))
  }
}
