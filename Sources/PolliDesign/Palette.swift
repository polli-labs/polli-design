// Colour. Each colour is a light and a dark sRGB value, derived from the
// Atelier Day cotton-rag paper / Night obsidian + vermilion palette in
// docs/tokens.md; the tests resolve every one in both appearances against
// that table. Amber is reserved exclusively for open authorship seams.

import SwiftUI

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

/// The neutral ground, ink and the one vermilion accent.
@available(macOS 26, *)
public enum Palette {
  /// Detail panes, the inspector, Pocket's page (Day: cotton-rag paper; Night: true obsidian).
  public static let ground = Color(light: 0xF2EFE9, dark: 0x0A0A0B)
  /// Window content, architectural plates and cards.
  public static let surface = Color(light: 0xF8F6F1, dark: 0x141416)
  /// Desk's rail tint, under the system sidebar material.
  public static let rail = Color(light: 0xEAE6DD, dark: 0x111113)
  /// A selected row, chips, tonal surfaces.
  public static let fill = Color(light: 0xEBE7DE, dark: 0x1C1B1E)
  /// Every divider and plate edge; unlit dots and meter ticks.
  public static let hairline = Color(light: 0xDED9CE, dark: 0x232220)
  /// Text, lit dots, active run bars, gauges (Day: deep carbon ink; Night: warm off-white).
  public static let ink = Color(light: 0x18181A, dark: 0xEFECE5)
  /// Metadata, captions.
  public static let inkSecondary = Color(light: 0x58554F, dark: 0x9E998F)
  /// Cluster labels, unread outlines, quiet gutters. Never body text.
  public static let inkTertiary = Color(light: 0x8C877D, dark: 0x66625B)
  /// The primary action, the needs-you count, high-conviction markers (Atelier vermilion).
  public static let accent = Color(light: 0xBF3F2A, dark: 0xE05842)
  /// Text on `accent`.
  public static let onAccent = Color(light: 0xF8F6F1, dark: 0x0A0A0B)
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
