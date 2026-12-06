// Glass is the control layer and nothing else: the system's sidebar and
// toolbar, and what floats over content. Content is opaque; never content on
// glass, glass on glass, or a hand-made blur imitating it.

import SwiftUI

/// One cluster of floating controls, so neighbours merge and morph. Buttons
/// inside are plain glass; give the one primary action `.glassProminent`.
@available(macOS 26, *)
public struct GlassCluster<Content: View>: View {
  var spacing: CGFloat
  var content: Content

  public init(spacing: CGFloat = Space.xs, @ViewBuilder content: () -> Content) {
    self.spacing = spacing
    self.content = content()
  }

  public var body: some View {
    GlassEffectContainer(spacing: spacing) {
      HStack(spacing: spacing) { content }
    }
    .buttonStyle(.glass)
  }
}

@available(macOS 26, *)
extension View {
  /// The pane's one floating cluster, at the bottom centre. Content scrolls
  /// under it, and its last line clears it.
  public func floatingBar<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
    safeAreaInset(edge: .bottom, spacing: 0) {
      GlassCluster(content: bar).padding(.bottom, Space.m)
    }
  }

  /// A moment of state where the person is looking ("Copied"), for an act
  /// whose result isn't otherwise visible. It rises from the bottom edge and
  /// leaves the same way; with Reduce Motion it fades. Pass nil to hide it.
  public func notice(_ text: String?, systemImage: String = "checkmark") -> some View {
    modifier(Notice(text: text, systemImage: systemImage))
  }
}

@available(macOS 26, *)
private struct Notice: ViewModifier {
  let text: String?
  let systemImage: String
  @Environment(\.accessibilityReduceMotion) private var reduced

  func body(content: Content) -> some View {
    content
      .overlay(alignment: .bottom) {
        if let text {
          Label(text, systemImage: systemImage)
            .typeface(.action)
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.xs)
            .glassEffect(.regular, in: .capsule)
            .padding(.bottom, Space.l)
            .transition(reduced ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            .allowsHitTesting(false)
        }
      }
      .animation(Motion.ease(Motion.quick), value: text)
      .onChange(of: text) { _, now in
        if let now { AccessibilityNotification.Announcement(now).post() }
      }
  }
}
