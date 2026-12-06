import SwiftUI

/// Anything counted over time: a column is a span of time, a lane is a
/// category, height is quantity in four steps on a lattice that stays visible
/// where the value is zero. Time not yet reached is empty. Bands are bounded
/// runs on the axis; marks are a person's dot or an agent's ring above it.
/// The caller owns the labels and the header readout; `scrub` is the column
/// pointed at, read out by the caller, never by a tooltip.
@available(macOS 26, *)
public struct DotMatrix: View {
  public struct Lane {
    public var counts: [Int]
    public var color: Color
    public init(counts: [Int], color: Color) {
      self.counts = counts
      self.color = color
    }
  }

  public struct Band {
    public var from: Double
    public var to: Double
    public var color: Color
    public var selected: Bool
    public init(
      from: Double, to: Double, color: Color = Palette.inkSecondary, selected: Bool = false
    ) {
      self.from = from
      self.to = to
      self.color = color
      self.selected = selected
    }
  }

  public struct Mark {
    public var column: Double
    public var filled: Bool
    public var selected: Bool
    public var color: Color
    public init(
      column: Double, filled: Bool = false, selected: Bool = false,
      color: Color = Palette.inkSecondary
    ) {
      self.column = column
      self.filled = filled
      self.selected = selected
      self.color = color
    }
  }

  public struct AxisLabel {
    public var column: Int
    public var text: String
    public init(column: Int, text: String) {
      self.column = column
      self.text = text
    }
  }

  public var columns: Int
  /// Last reached column (fractional positions draw the now line).
  public var now: Double
  public var lanes: [Lane]
  public var bands: [Band]
  public var marks: [Mark]
  public var labels: [AxisLabel]
  public var lattice: Color
  public var accessibilitySummary: String
  @Binding public var scrub: Int?
  private let ringRow: CGFloat = 14
  private let laneHeight: CGFloat = 16
  private let laneGap: CGFloat = 3
  private let axis: CGFloat = 14

  public init(
    columns: Int, now: Double, lanes: [Lane], bands: [Band] = [], marks: [Mark] = [],
    labels: [AxisLabel] = [], lattice: Color = Palette.hairline,
    accessibilitySummary: String, scrub: Binding<Int?>
  ) {
    self.columns = columns
    self.now = now
    self.lanes = lanes
    self.bands = bands
    self.marks = marks
    self.labels = labels
    self.lattice = lattice
    self.accessibilitySummary = accessibilitySummary
    self._scrub = scrub
  }

  /// The spike's four quantity steps; negative quantities are empty.
  nonisolated public static func level(_ count: Int) -> Int {
    switch count {
    case ...0: return 0
    case 1: return 1
    case 2...3: return 2
    case 4...7: return 3
    default: return 4
    }
  }

  private var lanesHeight: CGFloat { CGFloat(lanes.count) * (laneHeight + laneGap) }

  public var body: some View {
    GeometryReader { geo in
      Canvas { ctx, size in draw(&ctx, size) }
        .contentShape(Rectangle())
        .onContinuousHover { phase in
          switch phase {
          case .active(let point):
            guard columns > 0, geo.size.width > 0 else {
              scrub = nil
              return
            }
            scrub = min(max(Int(point.x / geo.size.width * CGFloat(columns)), 0), columns - 1)
          case .ended: scrub = nil
          }
        }
    }
    .frame(height: ringRow + lanesHeight + axis)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilitySummary)
    .accessibilityValue(scrub.map { String($0 + 1) } ?? "")
    .accessibilityAdjustableAction { direction in
      guard columns > 0 else { return }
      switch direction {
      case .increment: scrub = min((scrub ?? -1) + 1, columns - 1)
      case .decrement: scrub = max((scrub ?? columns) - 1, 0)
      @unknown default: break
      }
    }
  }

  private func draw(_ ctx: inout GraphicsContext, _ size: CGSize) {
    guard columns > 0, size.width > 0, now.isFinite else { return }
    let pitch = size.width / CGFloat(columns)
    let dot = max(0, min(pitch - 1.4, 2.8))
    let rowPitch = laneHeight / 4
    let top = ringRow
    let x = { (column: Double) in CGFloat(column) * pitch }

    for label in labels where (0..<columns).contains(label.column) {
      let dx = x(Double(label.column))
      if label.column > 0 {
        ctx.fill(
          Path(CGRect(x: dx - 0.25, y: top, width: 0.5, height: lanesHeight)),
          with: .color(Palette.hairline))
      }
      ctx.draw(
        Text(label.text).font(Typeface.caption.weight(.regular).font)
          .foregroundStyle(Palette.inkTertiary),
        at: CGPoint(x: dx + 2, y: top + lanesHeight + axis / 2), anchor: .leading)
    }

    for band in bands where band.from.isFinite && band.to.isFinite && band.to > band.from {
      let start = max(0, band.from)
      let end = min(Double(columns), band.to)
      guard end > start else { continue }
      let rect = CGRect(
        x: x(start), y: top - 2, width: max(x(end - start), 2.5), height: lanesHeight)
      ctx.fill(
        Path(roundedRect: rect, cornerRadius: 1.25),
        with: .color(band.color.opacity(band.selected ? 0.9 : 0.32)))
    }

    for (index, lane) in lanes.enumerated() {
      let y0 = top + CGFloat(index) * (laneHeight + laneGap)
      for column in 0..<columns where Double(column) <= now {
        let filled = Self.level(column < lane.counts.count ? lane.counts[column] : 0)
        for row in 0..<4 {
          let rect = CGRect(
            x: x(Double(column)) + (pitch - dot) / 2,
            y: y0 + laneHeight - CGFloat(row + 1) * rowPitch + (rowPitch - dot) / 2,
            width: dot, height: dot)
          ctx.fill(Path(ellipseIn: rect), with: .color(row < filled ? lane.color : lattice))
        }
      }
    }
    if now >= 0 && now < Double(columns) {
      ctx.fill(
        Path(CGRect(x: x(now) + pitch, y: top - 2, width: 0.5, height: lanesHeight)),
        with: .color(Palette.inkSecondary))
    }

    let cy = ringRow / 2 - 1
    for mark in marks
    where mark.column.isFinite && mark.column >= 0 && mark.column < Double(columns) {
      let radius: CGFloat = mark.selected ? 4.5 : 3.5
      let inset = radius + 0.7
      let center = CGPoint(
        x: min(max(x(mark.column) + pitch / 2, inset), max(inset, size.width - inset)), y: cy)
      let circle = Path(
        ellipseIn: CGRect(
          x: center.x - radius, y: cy - radius, width: radius * 2, height: radius * 2))
      if mark.selected {
        ctx.fill(
          Path(
            CGRect(
              x: center.x - 0.5, y: cy + radius, width: 1,
              height: lanesHeight + ringRow / 2 - radius)),
          with: .color(Palette.accent.opacity(0.55)))
      }
      if mark.selected || mark.filled {
        ctx.fill(circle, with: .color(mark.selected ? Palette.accent : mark.color))
      } else {
        ctx.stroke(circle, with: .color(mark.color), lineWidth: 1.4)
      }
    }
    if let column = scrub, (0..<columns).contains(column) {
      ctx.fill(
        Path(
          CGRect(x: x(Double(column)) + pitch / 2 - 0.5, y: top - 2, width: 1, height: lanesHeight)),
        with: .color(Palette.ink.opacity(0.45)))
    }
  }
}
