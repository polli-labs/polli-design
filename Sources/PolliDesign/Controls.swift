// Buttons on opaque content. Floating controls use the system's glass styles
// inside a `GlassCluster` instead.

import SwiftUI

/// A button on content: `surface` with a hairline for secondary actions,
/// Atelier vermilion `accent` for the pane's one primary action.
/// 28 pt high with a 6 pt radius on Desk; 48 pt and 10 pt on Pocket.
/// A disabled one dims to 40%.
@available(macOS 26, *)
public struct ActionButtonStyle: ButtonStyle {
  var primary: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.displayScale) private var scale
  @Environment(\.isEnabled) private var enabled

  public init(primary: Bool = false) { self.primary = primary }

  #if os(macOS)
    static let height = Size.control
    static let radius = Radius.s
  #else
    static let height = Size.pocketButton
    static let radius = Radius.m
  #endif

  public func makeBody(configuration: Configuration) -> some View {
    let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
    configuration.label
      .typeface(.action)
      .lineLimit(1)
      .padding(.horizontal, Space.m)
      .frame(minHeight: Self.height)
      .foregroundStyle(primary ? Palette.onAccent : Palette.ink)
      .background(primary ? Palette.accent : Palette.surface, in: shape)
      .overlay(
        shape.strokeBorder(primary ? .clear : Palette.hairline, lineWidth: 1 / scale)
      )
      .contentShape(shape)
      // A button that can't be pressed yet dims as an asleep host does.
      .opacity(enabled ? 1 : 0.4)
      .scaleEffect(configuration.isPressed && !reduced ? Motion.pressScale : 1)
      .animation(Motion.press, value: configuration.isPressed)
  }
}

@available(macOS 26, *)
extension ButtonStyle where Self == ActionButtonStyle {
  /// A button on content.
  public static var action: ActionButtonStyle { ActionButtonStyle() }
  /// The pane's one primary action.
  public static var primaryAction: ActionButtonStyle { ActionButtonStyle(primary: true) }
}
