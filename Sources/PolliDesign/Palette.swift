// Colour. Each colour is a light and a dark sRGB value, derived from the
// OKLCH in docs/tokens.md; the tests resolve every one in both appearances
// against that table. Nothing in the system is red.

import SwiftUI

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

/// The neutral ground, ink and the one accent.
@available(macOS 26, *)
public enum Palette {
  /// Detail panes, the inspector, Pocket's page.
  public static let ground = Color(light: 0xF7F3EA, dark: 0x191814)
  /// Window content, cards.
  public static let surface = Color(light: 0xFCFAF4, dark: 0x201F1A)
  /// Desk's rail tint, under the system sidebar material.
  public static let rail = Color(light: 0xEEE8DA, dark: 0x14130F)
  /// A selected row, chips, secondary buttons.
  public static let fill = Color(light: 0xE7E0CF, dark: 0x2E2C24)
  /// Every divider and card edge; unlit dots.
  public static let hairline = Color(light: 0xE1DACB, dark: 0x34322A)
  /// Text, lit dots, active run bars, gauges.
  public static let ink = Color(light: 0x1D1B16, dark: 0xEBE7DC)
  /// Metadata, captions.
  public static let inkSecondary = Color(light: 0x716B5E, dark: 0x9C9687)
  /// Cluster labels, unread outlines. Never body text.
  public static let inkTertiary = Color(light: 0xA49E91, dark: 0x686357)
  /// The primary action, the needs-you count, the Trust ring.
  public static let accent = Color(light: 0x2D5F3B, dark: 0x93C59F)
  /// Text on `accent`.
  public static let onAccent = Color(light: 0xFCFAF4, dark: 0x101911)
}

/// Who set a piece of text or a mark, in Grain's three states. A warm solid
/// rule is a person; a cool dashed rule with an origin label is an agent or a
/// paste; amber that breathes is an open seam. Amber means nothing else.
@available(macOS 26, *)
public enum Voice: CaseIterable, Sendable {
  case yours, theirs, open

  /// The text in this voice.
  public var text: Color {
    switch self {
    case .yours: Palette.ink
    case .theirs: Self.theirsText
    case .open: Self.openText
    }
  }

  /// The leading rule. For `open` it is the amber band.
  public var rule: Color {
    switch self {
    case .yours: Self.yoursRule
    case .theirs: Self.theirsRule
    case .open: Self.amber
    }
  }

  private static let theirsText = Color(light: 0x627080, dark: 0x8B9AAB)
  private static let openText = Color(light: 0x5D564E, dark: 0xBEB6AD)
  private static let yoursRule = Color(light: 0x4A3626, dark: 0xD2B8A5)
  private static let theirsRule = Color(light: 0xB4BEC9, dark: 0x4D5660)
  private static let amber = Color(light: 0xD9902A, dark: 0xE4A249)

  /// The rule's width in points.
  public var ruleWidth: CGFloat { self == .open ? 3 : 1 }

  /// The rule's dash and gap; empty for a solid rule.
  public var dash: [CGFloat] { self == .theirs ? [2, 2] : [] }

  /// The terminal's gutter glyph for this voice.
  public var glyph: Character {
    switch self {
    case .yours: "│"
    case .theirs: "╎"
    case .open: "≈"
    }
  }
}

@available(macOS 26, *)
extension Color {
  /// A colour that follows the appearance: `light` in light, `dark` in dark
  /// and in dark high contrast. Each value is 0xRRGGBB in sRGB.
  public init(light: UInt32, dark: UInt32) {
    #if os(macOS)
      self.init(
        nsColor: NSColor(name: nil) { appearance in
          let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
          return NSColor(srgb: isDark ? dark : light)
        })
    #else
      self.init(
        uiColor: UIColor { traits in
          UIColor(srgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    #endif
  }
}

#if os(macOS)
  extension NSColor {
    fileprivate convenience init(srgb hex: UInt32) {
      self.init(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
  }
#else
  extension UIColor {
    fileprivate convenience init(srgb hex: UInt32) {
      self.init(
        red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
  }
#endif
