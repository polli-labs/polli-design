// Two states of one thing, compared by looking: side by side where there is
// room, or one at a time in the same box. Text, config or a drawn piece of
// UI; the frame adds two labels and nothing else.

import SwiftUI

@available(macOS 26, *)
public enum ComparisonSide: Hashable, Sendable, CaseIterable {
  case before, after

  public var toggled: ComparisonSide { self == .before ? .after : .before }
}

@available(macOS 26, *)
public enum ComparisonMode: Hashable, Sendable {
  /// Both at once, a hairline between them.
  case split
  /// One at a time under a two-part switch. The box keeps the size of the
  /// larger state, so nothing below it moves.
  case toggle

  /// Split on Desk, toggle on Pocket.
  public static var platform: ComparisonMode {
    #if os(macOS)
      .split
    #else
      .toggle
    #endif
  }
}

@available(macOS 26, *)
public struct BeforeAfterFrame<Before: View, After: View>: View {
  var mode: ComparisonMode
  var labels: [ComparisonSide: String]
  var before: Before
  var after: After
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var side: ComparisonSide

  /// `showing` is the state a toggle opens on: `after`, what the primary
  /// action would leave.
  public init(
    mode: ComparisonMode = .platform, showing: ComparisonSide = .after,
    beforeLabel: String = "Before", afterLabel: String = "After",
    @ViewBuilder before: () -> Before, @ViewBuilder after: () -> After
  ) {
    self.mode = mode
    self.labels = [.before: beforeLabel, .after: afterLabel]
    self.before = before()
    self.after = after()
    _side = State(initialValue: showing)
  }

  public var body: some View {
    switch mode {
    case .split:
      HStack(alignment: .top, spacing: Space.s) {
        pane(.before) { before }
        Hairline(.vertical)
        pane(.after) { after }
      }
      .fixedSize(horizontal: false, vertical: true)
    case .toggle:
      VStack(alignment: .leading, spacing: Space.xs) {
        Picker("Compare", selection: $side) {
          ForEach(ComparisonSide.allCases, id: \.self) { side in
            Text(labels[side] ?? "").tag(side)
          }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
        ZStack(alignment: .topLeading) {
          layer(.before) { before }
          layer(.after) { after }
        }
        .animation(reduced ? nil : Motion.ease(Motion.quick), value: side)
      }
    }
  }

  private func pane(_ side: ComparisonSide, @ViewBuilder _ content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: Space.xxs) {
      SectionLabel(labels[side] ?? "")
      content()
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func layer(_ side: ComparisonSide, @ViewBuilder _ content: () -> some View) -> some View {
    content()
      .frame(maxWidth: .infinity, alignment: .leading)
      .opacity(self.side == side ? 1 : 0)
      .allowsHitTesting(self.side == side)
      .accessibilityHidden(self.side != side)
  }
}
