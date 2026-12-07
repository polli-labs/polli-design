// Buttons on opaque content. Floating controls use the system's glass styles
// inside a `GlassCluster` instead.

import SwiftUI

/// A button on content: `fill` for most, `accent` for the pane's one primary
/// action. 28 pt high with a 6 pt radius on Desk; 48 pt and 14 pt on Pocket.
/// A disabled one dims to 40%.
@available(macOS 26, *)
public struct ActionButtonStyle: ButtonStyle {
  var primary: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced
  @Environment(\.isEnabled) private var enabled

  public init(primary: Bool = false) { self.primary = primary }

  #if os(macOS)
    static let height = Size.control
    static let radius = Radius.s
  #else
    static let height = Size.pocketButton
    static let radius = Radius.l
  #endif

  public func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .typeface(.action)
      .lineLimit(1)
      .padding(.horizontal, Space.s)
      .frame(minHeight: Self.height)
      .foregroundStyle(primary ? Palette.onAccent : Palette.ink)
      .background(
        primary ? Palette.accent : Palette.fill,
        in: RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
      )
      .contentShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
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
