// Type. One family, SF Pro; SF Mono only for URIs, hashes, times and the
// three gutter glyphs. Sizes are Desk's on macOS and Pocket's on iOS, where
// Dynamic Type scales them from the text style each one names.

import SwiftUI

@available(macOS 26, *)
public struct Typeface: Sendable, Hashable {
  /// Points on Desk (macOS).
  public var desk: CGFloat
  /// Points on Pocket (iOS), before Dynamic Type.
  public var pocket: CGFloat
  public var deskWeight: Font.Weight
  public var pocketWeight: Font.Weight
  public var design: Font.Design
  /// The text style Dynamic Type scales this size with.
  public var textStyle: Font.TextStyle
  /// Line height as a multiple of the size: 1.4 for UI text, 1.5 to read.
  public var lineHeight: CGFloat

  public init(
    desk: CGFloat, pocket: CGFloat, weight: Font.Weight, pocketWeight: Font.Weight? = nil,
    design: Font.Design = .default, textStyle: Font.TextStyle, lineHeight: CGFloat = 1.4
  ) {
    self.desk = desk
    self.pocket = pocket
    self.deskWeight = weight
    self.pocketWeight = pocketWeight ?? weight
    self.design = design
    self.textStyle = textStyle
    self.lineHeight = lineHeight
  }

  /// This platform's size, unscaled.
  public var size: CGFloat {
    #if os(macOS)
      desk
    #else
      pocket
    #endif
  }

  /// This platform's weight.
  public var weight: Font.Weight {
    #if os(macOS)
      deskWeight
    #else
      pocketWeight
    #endif
  }

  /// The font at this platform's unscaled size, for a `Canvas` or an
  /// attributed string. Views use `.typeface(_:)`, which also scales.
  public var font: Font { .system(size: size, weight: weight, design: design) }

  /// The same face at another weight on both platforms.
  public func weight(_ weight: Font.Weight) -> Typeface {
    var face = self
    face.deskWeight = weight
    face.pocketWeight = weight
    return face
  }

  /// The same face set to be read: a saved post, an exhibit.
  public var reading: Typeface {
    var face = self
    face.lineHeight = 1.5
    return face
  }

  /// "Needs you" on Pocket. Desk has no screen title.
  public static let screenTitle = Typeface(
    desk: 30, pocket: 30, weight: .bold, textStyle: .largeTitle)
  /// The one big number in a pane. Desk only.
  public static let figure = Typeface(desk: 22, pocket: 22, weight: .semibold, textStyle: .title)
  /// A decision's question, set in editorial serif for typographic contrast against SF Pro body.
  public static let ask = Typeface(
    desk: 18, pocket: 21, weight: .medium, design: .serif, textStyle: .title3)
  /// Run and item titles. Desk only.
  public static let objectTitle = Typeface(
    desk: 17, pocket: 17, weight: .semibold, textStyle: .title2)
  /// The toolbar title, a host name. Desk only.
  public static let roomTitle = Typeface(
    desk: 14, pocket: 14, weight: .semibold, textStyle: .headline)
  /// Rows and text.
  public static let body = Typeface(desk: 13, pocket: 15, weight: .regular, textStyle: .body)
  /// A row's title: the table's 550, at the nearest system weight.
  public static let rowTitle = body.weight(.medium)
  /// A row's second line, facts.
  public static let meta = Typeface(desk: 12, pocket: 13, weight: .regular, textStyle: .footnote)
  /// Section labels. Origin labels use it at `.regular`.
  public static let caption = Typeface(
    desk: 11, pocket: 13, weight: .semibold, textStyle: .footnote)
  /// `polli://` pills, proof ids, times.
  public static let mono = Typeface(
    desk: 11.5, pocket: 13, weight: .regular, design: .monospaced, textStyle: .callout)
  /// Buttons.
  public static let action = Typeface(
    desk: 13, pocket: 16, weight: .medium, pocketWeight: .semibold, textStyle: .callout)
}

@available(macOS 26, *)
extension View {
  /// Sets a token's font, scaled by Dynamic Type on Pocket, and its line height.
  public func typeface(_ face: Typeface) -> some View {
    modifier(TypefaceModifier(face: face))
  }
}

@available(macOS 26, *)
private struct TypefaceModifier: ViewModifier {
  let face: Typeface
  @ScaledMetric private var size: CGFloat

  init(face: Typeface) {
    self.face = face
    _size = ScaledMetric(wrappedValue: face.size, relativeTo: face.textStyle)
  }

  func body(content: Content) -> some View {
    content
      .font(.system(size: size, weight: face.weight, design: face.design))
      .lineHeight(.exact(points: (size * face.lineHeight).rounded()))
  }
}
