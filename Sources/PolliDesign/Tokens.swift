// Space, radius, fixed sizes and motion. docs/tokens.md is the table these
// values are tested against.

import SwiftUI

/// Spacing on a 4-point grid. Views use these steps and no others.
@available(macOS 26, *)
public enum Space {
  /// Title to subtitle.
  public static let xxs: CGFloat = 4
  /// Between chips; dense row padding.
  public static let xs: CGFloat = 8
  /// Row padding; text inset from any edge.
  public static let s: CGFloat = 12
  /// Card padding; Pocket page margin.
  public static let m: CGFloat = 16
  /// Pane padding; between groups.
  public static let l: CGFloat = 24
  /// Between sections.
  public static let xl: CGFloat = 32
}

/// Corner radii. A nested shape is concentric: use `ConcentricRectangle`
/// inside a container shape rather than a second literal.
@available(macOS 26, *)
public enum Radius {
  /// Thumbnails, run bars.
  public static let xs: CGFloat = 4
  /// Rail rows, Desk buttons.
  public static let s: CGFloat = 6
  /// List rows, exhibit boxes.
  public static let m: CGFloat = 10
  /// Desk cards, sheets, Pocket buttons and pin tiles.
  public static let l: CGFloat = 14
  /// Pocket cards.
  public static let xl: CGFloat = 22
}

/// Fixed sizes.
@available(macOS 26, *)
public enum Size {
  /// Desk's rail.
  public static let rail: CGFloat = 204
  /// Desk's toolbar.
  public static let toolbar: CGFloat = 52
  /// A Desk button.
  public static let control: CGFloat = 28
  /// A Desk field or pill (jump bar, URI pill).
  public static let field: CGFloat = 30
  /// A Pocket button.
  public static let pocketButton: CGFloat = 48
  /// Pocket's dock.
  public static let pocketDock: CGFloat = 50
  /// The smallest touch target.
  public static let touchTarget: CGFloat = 44
  /// The widest a line of reading text runs: about 72 characters with generous plate margins.
  public static let measure: CGFloat = 480
}

/// One curve, a few durations. Ease out, never in; nothing bounces; a key
/// press never starts an animation.
@available(macOS 26, *)
public enum Motion {
  /// `cubic-bezier(.23, 1, .32, 1)`: starts at once, settles softly.
  public static let curve: [Double] = [0.23, 1, 0.32, 1]
  /// Press, hover, toggle, the Jump sheet.
  public static let quick: Double = 0.16
  /// Room change, seam recolour, fold, a proof row.
  public static let base: Double = 0.22
  /// Desk stepping back as Pocket comes forward.
  public static let surface: Double = 0.42
  /// One full cycle of an open seam's breathing, ease-in-out.
  public static let breathe: Double = 2.4
  /// Delay between neighbours in a ripple.
  public static let rippleStagger: Double = 0.016
  /// Each item's own duration in a ripple.
  public static let rippleEach: Double = 0.4
  /// A whole ripple finishes under this.
  public static let rippleLimit: Double = 0.7
  /// A count rolling to its new value, ease-out.
  public static let roll: Double = 0.6
  /// A press scales to this.
  public static let pressScale: CGFloat = 0.97
  /// A full-width row's press: the same press, scaled down for its width.
  public static let rowPressScale: CGFloat = 0.985

  /// The curve over `duration`.
  public static func ease(_ duration: Double) -> Animation {
    .timingCurve(curve[0], curve[1], curve[2], curve[3], duration: duration)
  }
  /// A press, and its release.
  public static var press: Animation { ease(quick) }
  /// Rows making room or closing it; a room changing.
  public static var fold: Animation { ease(base) }
  /// Reduce Motion moves nothing: layout changes apply at once.
  public static func fold(reduced: Bool) -> Animation? { reduced ? nil : fold }
  /// Open seams only. Reduce Motion holds the seam at full opacity instead.
  public static var breathing: Animation {
    .easeInOut(duration: breathe / 2).repeatForever(autoreverses: true)
  }
  /// A count changing. Reduce Motion applies it at once.
  public static func rolling(reduced: Bool) -> Animation? {
    reduced ? nil : .easeOut(duration: roll)
  }
  /// The delay for item `index` of a ripple, capped so the whole ripple
  /// ends under `rippleLimit`. Reduce Motion applies a ripple at once.
  public static func rippleDelay(_ index: Int, reduced: Bool = false) -> Double {
    reduced ? 0 : min(Double(max(index, 0)) * rippleStagger, rippleLimit - rippleEach)
  }
  /// What a fold made room for, fading in once the room is open. Reduce
  /// Motion keeps the fade and drops the wait.
  public static func arrival(reduced: Bool) -> AnyTransition {
    .asymmetric(
      insertion: .opacity.animation(reduced ? ease(quick) : ease(quick).delay(base)),
      removal: .identity)
  }
  /// The system setting, for code outside a view's environment.
  @MainActor public static var reduced: Bool {
    #if os(macOS)
      NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    #else
      UIAccessibility.isReduceMotionEnabled
    #endif
  }
}
