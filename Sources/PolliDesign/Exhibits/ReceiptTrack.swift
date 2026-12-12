// A measured change as a receipt: the two numbers and the two bars, no
// sentence. The text and the bar math are plain Swift, so a test or a CLI
// reads exactly what the view draws.

import SwiftUI

/// One measurement before and after a change. A value that wasn't measured
/// has no `MetricDelta`: leave the row out rather than passing zero.
@available(macOS 26, *)
public struct MetricDelta: Hashable, Sendable {
  public enum Unit: Hashable, Sendable {
    /// Bytes, in the Finder's decimal steps: `81.9 MB`, `0 B`.
    case bytes
    /// Seconds: `130 µs`, `320 ms`, `4.0 s`, `2.5 min`, `1.5 h`.
    case seconds
    /// A whole count: `1,204`.
    case count
    /// A fraction of one: 0.94 is `94%`.
    case percent
  }

  public var label: String
  public var before: Double
  public var after: Double
  public var unit: Unit

  public init(_ label: String, before: Double, after: Double, unit: Unit) {
    self.label = label
    self.before = before
    self.after = after
    self.unit = unit
  }

  public var beforeText: String { Self.format(before, unit) }
  public var afterText: String { Self.format(after, unit) }

  /// `81.9 MB → 0 B`
  public var text: String { "\(beforeText) → \(afterText)" }

  /// For VoiceOver: "Footprint, 81.9 MB to 0 B".
  public var spoken: String { "\(label), \(beforeText) to \(afterText)" }

  /// The change as a fraction of `before`; nil when `before` is zero, where
  /// no ratio exists.
  public var change: Double? { before == 0 ? nil : (after - before) / abs(before) }

  /// `−63%`, `+12%`, `0%`; nil when `change` is.
  public var changeText: String? {
    guard let change else { return nil }
    let percent = Int((abs(change) * 100).rounded())
    return percent == 0 ? "0%" : "\(change < 0 ? "−" : "+")\(percent)%"
  }

  /// Each bar's length as a share of the longer one, 0 to 1.
  public var fractions: (before: Double, after: Double) {
    let longest = max(abs(before), abs(after))
    guard longest > 0, longest.isFinite else { return (0, 0) }
    return (abs(before) / longest, abs(after) / longest)
  }

  /// A value in its unit, the same in every locale so columns of receipts
  /// agree. A value that isn't a number reads `–`.
  public static func format(_ value: Double, _ unit: Unit) -> String {
    guard value.isFinite else { return "–" }
    let sign = value < 0 ? "−" : ""
    let v = abs(value)
    switch unit {
    case .bytes:
      return sign + stepped(v, base: 1000, units: ["B", "KB", "MB", "GB", "TB", "PB"])
    case .seconds:
      if v == 0 { return "0 s" }
      if v < 0.0009995 { return "\(sign)\(Int((v * 1_000_000).rounded())) µs" }
      if v < 0.9995 { return "\(sign)\(Int((v * 1000).rounded())) ms" }
      if v < 59.95 { return sign + tenths(v) + " s" }
      if v < 3597 { return sign + tenths(v / 60) + " min" }
      return sign + tenths(v / 3600) + " h"
    case .count:
      return sign + grouped(Int(v.rounded()))
    case .percent:
      return "\(sign)\(Int((v * 100).rounded()))%"
    }
  }

  /// The largest unit that keeps the number under `base`. The first unit is
  /// whole; the rest carry one decimal.
  private static func stepped(_ value: Double, base: Double, units: [String]) -> String {
    var v = value
    var step = 0
    // 999.95 would print as 1000.0: move up a unit instead.
    while step < units.count - 1, v >= base - 0.05 || (step == 0 && v >= base - 0.5) {
      v /= base
      step += 1
    }
    return step == 0 ? "\(Int(v.rounded())) \(units[0])" : "\(tenths(v)) \(units[step])"
  }

  private static func tenths(_ value: Double) -> String {
    let scaled = Int((value * 10).rounded())
    return "\(scaled / 10).\(scaled % 10)"
  }

  private static func grouped(_ value: Int) -> String {
    var out = ""
    for (i, digit) in String(value).reversed().enumerated() {
      if i > 0, i % 3 == 0 { out.append(",") }
      out.append(digit)
    }
    return String(out.reversed())
  }
}

/// Receipts for a change: a row per measurement, stepped precision bars
/// (before above after on one scale), and tabular monospace figures so
/// columns align. A value of zero lights no segments; the empty grid is
/// the statement.
@available(macOS 26, *)
public struct ReceiptTrack: View {
  var deltas: [MetricDelta]
  @Environment(\.accessibilityReduceMotion) private var reduced

  public init(_ deltas: [MetricDelta]) { self.deltas = deltas }

  /// A bar's width in `width`. A value above zero never rounds away: it
  /// keeps at least the bar's own height, so it reads as a dot.
  nonisolated public static func barWidth(_ fraction: Double, in width: CGFloat) -> CGFloat {
    guard fraction > 0, width > 0 else { return 0 }
    return min(max((CGFloat(min(fraction, 1)) * width).rounded(), barHeight), width)
  }

  /// Number of lit cells out of `count` for a stepped meter. Any positive
  /// fraction lights at least one cell so a sharp drop stays legible.
  nonisolated public static func litSegments(_ fraction: Double, of count: Int = 24) -> Int {
    guard fraction > 0, count > 0 else { return 0 }
    return min(max(Int((min(fraction, 1) * Double(count)).rounded()), 1), count)
  }

  nonisolated static let barHeight = Space.xxs
  nonisolated private static let segmentCount = 24
  nonisolated private static let segmentHeight: CGFloat = 6

  public var body: some View {
    Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.xs, verticalSpacing: 0) {
      ForEach(Array(deltas.enumerated()), id: \.offset) { index, delta in
        GridRow {
          Text(delta.label)
            .typeface(.meta)
            .foregroundStyle(Palette.inkSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
          Text(delta.beforeText)
            .typeface(.mono)
            .foregroundStyle(Palette.inkSecondary)
            .gridColumnAlignment(.trailing)
          Text("→")
            .typeface(.mono)
            .foregroundStyle(Palette.inkTertiary)
          Text(delta.afterText)
            .typeface(.mono.weight(.medium))
            .foregroundStyle(Palette.ink)
            .gridColumnAlignment(.trailing)
          if let changeText = delta.changeText {
            Text(changeText)
              .typeface(.mono.weight(.medium))
              .foregroundStyle(Palette.accent)
              .gridColumnAlignment(.trailing)
          }
        }
        .monospacedDigit()
        .lineLimit(1)
        .padding(.top, index == 0 ? 0 : Space.m)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(delta.spoken)
        GridRow {
          VStack(spacing: 3) {
            steppedBar(delta.fractions.before, color: Palette.inkTertiary)
            steppedBar(delta.fractions.after, color: Palette.accent)
          }
          .gridCellColumns(delta.changeText == nil ? 4 : 5)
          .padding(.top, Space.xs)
          .accessibilityHidden(true)
        }
      }
    }
  }

  private func steppedBar(_ fraction: Double, color: Color) -> some View {
    let lit = Self.litSegments(fraction, of: Self.segmentCount)
    return Canvas { ctx, size in
      let count = Self.segmentCount
      let gap: CGFloat = 2
      let cellWidth = max((size.width - gap * CGFloat(count - 1)) / CGFloat(count), 1)
      for i in 0..<count {
        let rect = CGRect(
          x: CGFloat(i) * (cellWidth + gap),
          y: 0,
          width: cellWidth,
          height: size.height
        )
        ctx.fill(
          Path(roundedRect: rect, cornerRadius: 1),
          with: .color(i < lit ? color : Palette.hairline)
        )
      }
    }
    .frame(height: Self.segmentHeight)
    .animation(Motion.fold(reduced: reduced), value: lit)
  }
}
