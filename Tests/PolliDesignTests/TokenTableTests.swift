// Every value in docs/tokens.md that names a Swift token is the value the
// package ships. Colours are resolved through SwiftUI in both appearances.

import Foundation
import SwiftUI
import Testing

@testable import PolliDesign

@available(macOS 26, *)
private enum Shipped {
  static let colors: [String: Color] = [
    "Palette.ground": Palette.ground, "Palette.surface": Palette.surface,
    "Palette.rail": Palette.rail, "Palette.fill": Palette.fill,
    "Palette.hairline": Palette.hairline, "Palette.ink": Palette.ink,
    "Palette.inkSecondary": Palette.inkSecondary, "Palette.inkTertiary": Palette.inkTertiary,
    "Palette.accent": Palette.accent, "Palette.onAccent": Palette.onAccent,
    "Voice.yours.text": Voice.yours.text, "Voice.yours.rule": Voice.yours.rule,
    "Voice.theirs.text": Voice.theirs.text, "Voice.theirs.rule": Voice.theirs.rule,
    "Voice.open.text": Voice.open.text, "Voice.open.rule": Voice.open.rule,
  ]

  static let faces: [String: Typeface] = [
    "Typeface.screenTitle": .screenTitle, "Typeface.figure": .figure, "Typeface.ask": .ask,
    "Typeface.objectTitle": .objectTitle, "Typeface.roomTitle": .roomTitle,
    "Typeface.body": .body, "Typeface.rowTitle": .rowTitle, "Typeface.meta": .meta,
    "Typeface.caption": .caption, "Typeface.mono": .mono, "Typeface.action": .action,
  ]

  static let points: [String: CGFloat] = [
    "Space.xxs": Space.xxs, "Space.xs": Space.xs, "Space.s": Space.s, "Space.m": Space.m,
    "Space.l": Space.l, "Space.xl": Space.xl,
    "Radius.xs": Radius.xs, "Radius.s": Radius.s, "Radius.m": Radius.m, "Radius.l": Radius.l,
    "Radius.xl": Radius.xl,
    "Size.rail": Size.rail, "Size.toolbar": Size.toolbar, "Size.control": Size.control,
    "Size.field": Size.field, "Size.pocketButton": Size.pocketButton,
    "Size.pocketDock": Size.pocketDock, "Size.touchTarget": Size.touchTarget,
    "Size.measure": Size.measure,
  ]

  static let motion: [String: [Double]] = [
    "Motion.curve": Motion.curve, "Motion.quick": [Motion.quick], "Motion.base": [Motion.base],
    "Motion.surface": [Motion.surface], "Motion.breathe": [Motion.breathe],
    "Motion.rippleStagger": [Motion.rippleStagger], "Motion.rippleEach": [Motion.rippleEach],
    "Motion.rippleLimit": [Motion.rippleLimit], "Motion.roll": [Motion.roll],
    "Motion.pressScale": [Double(Motion.pressScale)],
    "Motion.rowPressScale": [Double(Motion.rowPressScale)],
  ]
}

/// The rows of every table in docs/tokens.md whose header has `column`.
private func rows(with column: String) throws -> [[String: String]] {
  let url = URL(filePath: #filePath).deletingLastPathComponent()
    .appending(path: "../../docs/tokens.md").standardized
  let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
  var out: [[String: String]] = []
  var header: [String]?
  for line in lines {
    guard line.hasPrefix("|") else {
      header = nil
      continue
    }
    let cells = line.split(separator: "|", omittingEmptySubsequences: false).dropFirst()
      .dropLast().map { $0.trimmingCharacters(in: .whitespaces).replacing("`", with: "") }
    if header == nil {
      header = cells
    } else if let header, !cells.allSatisfy({ $0.allSatisfy { "-: ".contains($0) } }),
      header.contains(column)
    {
      out.append(Dictionary(uniqueKeysWithValues: zip(header, cells)))
    }
  }
  return out
}

/// SwiftUI resolves an AppKit-backed colour on the main thread.
@available(macOS 26, *)
@MainActor
private func hex(_ color: Color, _ scheme: ColorScheme) -> String {
  var environment = EnvironmentValues()
  environment.colorScheme = scheme
  let c = color.resolve(in: environment)
  let byte = { (v: Float) in Int((v * 255).rounded()) }
  return String(format: "#%02x%02x%02x", byte(c.red), byte(c.green), byte(c.blue))
}

@available(macOS 26, *)
@Test @MainActor func colorsMatchTheTableInBothAppearances() throws {
  let table = try rows(with: "Light").filter { $0["Swift"] != nil }
  #expect(Set(table.compactMap { $0["Swift"] }) == Set(Shipped.colors.keys))
  for row in table {
    let name = try #require(row["Swift"])
    let color = try #require(Shipped.colors[name], "\(name) is in the table but not tested")
    #expect(hex(color, .light) == row["Light"], "\(name) light")
    #expect(hex(color, .dark) == row["Dark"], "\(name) dark")
  }
}

@available(macOS 26, *)
@Test func typeMatchesTheTable() throws {
  let weights: [String: Font.Weight] = [
    "regular": .regular, "medium": .medium, "semibold": .semibold, "bold": .bold,
  ]
  let styles: [String: Font.TextStyle] = [
    "largeTitle": .largeTitle, "title": .title, "title2": .title2, "title3": .title3,
    "headline": .headline, "body": .body, "callout": .callout, "footnote": .footnote,
  ]
  let table = try rows(with: "Desk pt")
  #expect(Set(table.compactMap { $0["Swift"] }) == Set(Shipped.faces.keys))
  for row in table {
    let name = try #require(row["Swift"])
    let face = try #require(Shipped.faces[name])
    #expect(face.desk == CGFloat(Double(row["Desk pt"] ?? "") ?? -1), "\(name) Desk size")
    #expect(face.pocket == CGFloat(Double(row["Pocket pt"] ?? "") ?? -1), "\(name) Pocket size")
    #expect(face.deskWeight == weights[row["Desk weight"] ?? ""], "\(name) Desk weight")
    #expect(face.pocketWeight == weights[row["Pocket weight"] ?? ""], "\(name) Pocket weight")
    #expect(face.textStyle == styles[row["Scales with"] ?? ""], "\(name) text style")
    #expect(face.lineHeight == 1.4)
    let expectedDesign: Font.Design =
      switch name {
      case "Typeface.mono": .monospaced
      case "Typeface.ask": .serif
      default: .default
      }
    #expect(face.design == expectedDesign)
  }
  #expect(Typeface.body.reading.lineHeight == 1.5)
}

@available(macOS 26, *)
@Test func spaceRadiusAndSizesMatchTheTable() throws {
  let table = try rows(with: "pt").filter { $0["Desk pt"] == nil }
  #expect(Set(table.compactMap { $0["Swift"] }) == Set(Shipped.points.keys))
  for row in table {
    let name = try #require(row["Swift"])
    #expect(Shipped.points[name] == CGFloat(Double(row["pt"] ?? "") ?? -1), "\(name)")
  }
}

@available(macOS 26, *)
@Test func motionMatchesTheTable() throws {
  let table = try rows(with: "Value").filter { $0["Swift"]?.hasPrefix("Motion.") == true }
  #expect(Set(table.compactMap { $0["Swift"] }) == Set(Shipped.motion.keys))
  for row in table {
    let name = try #require(row["Swift"])
    let value = (row["Value"] ?? "").split(separator: ",").compactMap {
      Double($0.trimmingCharacters(in: .whitespaces))
    }
    #expect(Shipped.motion[name] == value, "\(name)")
  }
}

@available(macOS 26, *)
@Test func spacingIsOneFourPointScale() {
  let steps = [Space.xxs, Space.xs, Space.s, Space.m, Space.l, Space.xl]
  #expect(steps == [4, 8, 12, 16, 24, 32])
  #expect(steps.allSatisfy { $0.truncatingRemainder(dividingBy: 4) == 0 })
}
