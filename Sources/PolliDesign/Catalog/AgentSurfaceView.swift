// The one renderer for a schema-1 document: every component drawn with this
// package's parts, the data model held here, a press handed to the app as an
// `AgentAction`. All text is set verbatim; nothing is parsed as markup.

import SwiftUI

/// A decision an agent sent, drawn as a card: the exhibit on `ground`, the
/// ask, the inputs, the actions, who asked.
@available(macOS 26, *)
public struct AgentSurfaceView: View {
  var surface: AgentSurface
  var onAction: @MainActor (AgentAction) -> Void
  @State private var data: JSONValue
  /// Pointers the person has written, kept when the asker sends a newer
  /// document for the same surface.
  @State private var touched: Set<String> = []

  public init(_ surface: AgentSurface, onAction: @escaping @MainActor (AgentAction) -> Void) {
    self.surface = surface
    self.onAction = onAction
    _data = State(initialValue: surface.data)
  }

  /// `next`, with what the person wrote at each of `touched` carried over.
  nonisolated public static func carry(
    _ touched: Set<String>, from data: JSONValue, into next: JSONValue
  )
    -> JSONValue
  {
    var out = next
    for pointer in touched.sorted() {
      if let value = data.value(at: pointer) { out.set(value, at: pointer) }
    }
    return out
  }

  public var body: some View {
    let decision = surface.decision
    let provenance = AttentionCard<EmptyView>.Provenance(
      decision.origin, voice: decision.voice, raised: decision.raised, proof: decision.proof)
    VStack(alignment: .leading, spacing: Space.l) {
      VStack(alignment: .leading, spacing: Space.m) {
        ForEach(Array(decision.exhibit.enumerated()), id: \.element) { index, id in
          if index > 0 { Hairline() }
          part(id)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Hairline()
      VStack(alignment: .leading, spacing: Space.m) {
        Text(verbatim: decision.ask)
          .typeface(.ask)
          .foregroundStyle(Palette.ink)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityAddTraits(.isHeader)
        ForEach(decision.children, id: \.self) { id in part(id) }
      }
      VStack(alignment: .leading, spacing: Space.s) {
        Hairline()
        ProvenanceLine(
          origin: provenance.origin, voice: provenance.voice, raised: provenance.raised,
          proof: provenance.proof
        ) {
          provenance.line(now: $0)
        }
      }
    }
    .modifier(CardChrome())
    .onChange(of: surface) { old, new in
      if old.id == new.id {
        data = Self.carry(touched, from: data, into: new.data)
      } else {
        data = new.data
        touched = []
      }
    }
  }

  @ViewBuilder
  private func part(_ id: String) -> some View {
    switch surface.parts[id] {
    case .liveProbe(let probe): LiveProbeView(probe: probe)
    case .moveDiff(let move): MoveDiffView(move: move)
    case .hostMatrix(let matrix): HostMatrixView(matrix: matrix)
    case .highlightedText(let text): HighlightedTextView(text: text)
    case .choiceGroup(let group):
      ChoiceGroupView(
        group: group,
        selection: Binding(
          get: { data.value(at: group.value)?.string },
          set: { write($0.map(JSONValue.string) ?? .null, at: group.value) }))
    case .multiChecklist(let list):
      MultiChecklistView(
        list: list,
        picked: Binding(
          get: { (data.value(at: list.value)?.array ?? []).compactMap(\.string) },
          set: { write(.array($0.map(JSONValue.string)), at: list.value) }))
    case .inlineNote(let note):
      InlineNoteView(
        note: note,
        text: Binding(
          get: { data.value(at: note.value)?.string ?? "" },
          set: { write(.string($0), at: note.value) }))
    case .actionBar(let bar):
      ActionRow(
        bar.actions.map { action in
          ActionRow.Item(action.label, enabled: AgentSurface.isEnabled(action, data: data)) {
            onAction(surface.press(action, on: id, data: data))
          }
        })
    case nil: EmptyView()
    }
  }

  private func write(_ value: JSONValue, at pointer: String) {
    data.set(value, at: pointer)
    touched.insert(pointer)
  }
}

// MARK: - Exhibit parts

/// A modernist status marker and two lines: what was probed and the check,
/// a tabular monospace reading and quiet live age at the trailing edge, and a
/// stepped receipt when it measured a change.
@available(macOS 26, *)
struct LiveProbeView: View {
  var probe: AgentSurface.LiveProbe

  var body: some View {
    TimelineView(.periodic(from: .now, by: 60)) { context in
      let tooltip = Self.footnote(probe, now: context.date)
      let meta = [
        probe.observed.map { Age.text(since: $0, now: context.date) },
        probe.proof,
      ].compactMap { $0 }.joined(separator: " · ")
      VStack(alignment: .leading, spacing: Space.s) {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
          statusMark
            .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
          VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: probe.subject).typeface(.rowTitle).foregroundStyle(Palette.ink)
            Text(verbatim: probe.check).typeface(.meta).foregroundStyle(Palette.inkSecondary)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          if probe.reading != nil || !meta.isEmpty {
            VStack(alignment: .trailing, spacing: 2) {
              if let reading = probe.reading {
                Text(verbatim: reading)
                  .typeface(.mono)
                  .monospacedDigit()
                  .fontWeight(probe.state == .failed ? .medium : nil)
                  .foregroundStyle(probe.state == .failed ? Palette.ink : Palette.inkSecondary)
                  .multilineTextAlignment(.trailing)
                  .lineLimit(2)
                  .fixedSize(horizontal: false, vertical: true)
              }
              if !meta.isEmpty {
                Text(verbatim: meta)
                  .typeface(.mono)
                  .monospacedDigit()
                  .foregroundStyle(Palette.inkTertiary)
                  .lineLimit(1)
                  .truncationMode(.middle)
              }
            }
          }
        }
        if let metric = probe.metric {
          ReceiptTrack([metric])
        }
      }
      // A probe that couldn't run dims, as an asleep host does.
      .opacity(probe.state == .unavailable ? 0.45 : 1)
      .help(tooltip)
      .accessibilityElement(children: .combine)
      .accessibilityValue(probe.state.rawValue)
      .accessibilityHint(tooltip)
    }
  }

  private var statusMark: some View {
    let filled = probe.state == .ok
    let color = probe.state == .unavailable ? Palette.inkTertiary : Palette.ink
    return Rectangle()
      .strokeBorder(color, lineWidth: filled ? 0 : 1.5)
      .background(Rectangle().fill(filled ? color : .clear))
      .frame(width: 7, height: 7)
  }

  /// "Observed 4 min ago · PL-1395"
  nonisolated static func footnote(
    _ probe: AgentSurface.LiveProbe, now: Date, locale: Locale = .autoupdatingCurrent
  ) -> String {
    let observed = probe.observed.map {
      "Observed \(Age.text(since: $0, now: now, locale: locale))"
    }
    return [observed, probe.proof].compactMap { $0 }.joined(separator: " · ")
  }
}

/// The moved lines struck where they were and washed where they land, in a
/// `BeforeAfterFrame` labelled with the two places.
@available(macOS 26, *)
struct MoveDiffView: View {
  var move: AgentSurface.MoveDiff

  var body: some View {
    BeforeAfterFrame(beforeLabel: move.from, afterLabel: move.to) {
      lines(move.lines, mark: "del")
    } after: {
      lines(move.becomes ?? move.lines, mark: "ins")
    }
  }

  private func lines(_ lines: [String], mark: String) -> some View {
    VStack(alignment: .leading, spacing: Space.xxs) {
      ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
        MarkedText(Passage(path: "", runs: [Run(m: mark, s: line)]))
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

/// Hosts down, facts across; a cell that isn't what most hosts show is set
/// in ink on `fill`, and an asleep host's row dims.
@available(macOS 26, *)
struct HostMatrixView: View {
  var matrix: AgentSurface.HostMatrix

  var body: some View {
    // Scrolls sideways only when the columns don't fit.
    ViewThatFits(in: .horizontal) {
      grid
      ScrollView(.horizontal, showsIndicators: false) { grid }
    }
  }

  private var grid: some View {
    let differs = matrix.differs
    return Grid(
      alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.m, verticalSpacing: Space.xs
    ) {
      GridRow {
        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
        ForEach(Array(matrix.columns.enumerated()), id: \.offset) { _, column in
          SectionLabel(column)
        }
      }
      Hairline()
        .gridCellUnsizedAxes(.horizontal)
      ForEach(Array(matrix.rows.enumerated()), id: \.offset) { r, row in
        GridRow {
          Text(verbatim: row.host).typeface(.rowTitle).foregroundStyle(Palette.ink)
          ForEach(Array(row.cells.enumerated()), id: \.offset) { c, cell in
            let odd = differs[r][c]
            Text(verbatim: cell ?? "–")
              .typeface(.mono)
              .monospacedDigit()
              .fontWeight(odd ? .medium : nil)
              .foregroundStyle(odd ? Palette.ink : Palette.inkSecondary)
              .padding(.horizontal, odd ? Space.xxs : 0)
              .background(
                odd ? Palette.fill : .clear,
                in: RoundedRectangle(cornerRadius: Radius.xs, style: .continuous))
          }
        }
        .lineLimit(1)
        .opacity(row.asleep ? 0.4 : 1)
        .accessibilityElement(children: .combine)
      }
    }
    .fixedSize()
  }
}

/// A passage in its voices: a person's in ink; an agent's or a paste's in
/// the cool text with a dashed underline; an open seam on amber.
@available(macOS 26, *)
struct HighlightedTextView: View {
  var text: AgentSurface.HighlightedText

  var body: some View {
    VStack(alignment: .leading, spacing: Space.xxs) {
      if let source = text.source {
        Text(verbatim: source)
          .typeface(Typeface.caption.weight(.regular))
          .foregroundStyle(Palette.inkSecondary)
      }
      Text(Self.attributed(text.spans))
        .typeface(.body.reading)
        .fixedSize(horizontal: false, vertical: true)
        .textSelection(.enabled)
    }
  }

  /// The wash behind an open seam.
  static let openWash = Voice.open.rule.opacity(0.16)

  /// The spans joined as written, each in its voice.
  static func attributed(_ spans: [AgentSurface.HighlightedText.Span]) -> AttributedString {
    var out = AttributedString()
    for span in spans {
      var a = AttributedString(span.text)
      a.foregroundColor = span.voice.text
      switch span.voice {
      case .yours: break
      case .theirs:
        a.underlineStyle = Text.LineStyle(pattern: .dash, color: Voice.theirs.rule)
      case .open:
        a.underlineStyle = Text.LineStyle(pattern: .solid, color: Voice.open.rule)
        a.backgroundColor = openWash
      }
      out += a
    }
    return out
  }
}

// MARK: - Inputs

/// One row per option; the picked row sits on `fill` with a solid dot.
@available(macOS 26, *)
struct ChoiceGroupView: View {
  var group: AgentSurface.ChoiceGroup
  @Binding var selection: String?

  var body: some View {
    VStack(alignment: .leading, spacing: Space.xs) {
      if let label = group.label { SectionLabel(label) }
      ForEach(group.options, id: \.value) { option in
        let picked = selection == option.value
        Button {
          selection = option.value
        } label: {
          OptionRow(option: option, recommended: group.recommended == option.value, picked: picked)
          {
            Ring(
              filled: picked, color: picked ? Palette.accent : Palette.inkTertiary, size: Space.s)
          }
        }
        .buttonStyle(Pressable(row: true))
        .accessibilityAddTraits(picked ? [.isSelected] : [])
      }
    }
  }
}

/// One row per item with a box; a count of what is picked.
@available(macOS 26, *)
struct MultiChecklistView: View {
  var list: AgentSurface.MultiChecklist
  @Binding var picked: [String]

  var body: some View {
    VStack(alignment: .leading, spacing: Space.xs) {
      HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
        if let label = list.label { SectionLabel(label) }
        Spacer(minLength: Space.xs)
        Text(verbatim: "\(picked.count) of \(list.items.count)")
          .typeface(.mono)
          .monospacedDigit()
          .foregroundStyle(Palette.inkSecondary)
          .contentTransition(.numericText())
      }
      ForEach(list.items, id: \.value) { item in
        let on = picked.contains(item.value)
        Button {
          // Keep the document's order, whatever order they're ticked in.
          let next = on ? picked.filter { $0 != item.value } : picked + [item.value]
          picked = list.items.map(\.value).filter(next.contains)
        } label: {
          OptionRow(option: item, recommended: false, picked: on) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
              .strokeBorder(on ? Palette.accent : Palette.inkTertiary, lineWidth: on ? 0 : 1.5)
              .background(
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                  .fill(on ? Palette.accent : .clear)
              )
              .overlay {
                if on {
                  Image(systemName: "checkmark")
                    .typeface(.caption)
                    .imageScale(.small)
                    .foregroundStyle(Palette.onAccent)
                }
              }
              .frame(width: Space.m, height: Space.m)
          }
        }
        .buttonStyle(Pressable(row: true))
        .accessibilityAddTraits(on ? [.isSelected] : [])
      }
    }
  }
}

/// A pickable row: crisp hairline framing, geometric mark, label, quiet
/// recommendation tag, and detail line.
@available(macOS 26, *)
private struct OptionRow<Mark: View>: View {
  var option: AgentSurface.Option
  var recommended: Bool
  var picked: Bool
  @ViewBuilder var mark: Mark
  @Environment(\.displayScale) private var scale

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: Radius.s, style: .continuous)
    HStack(alignment: .firstTextBaseline, spacing: Space.s) {
      mark.alignmentGuide(.firstTextBaseline) { $0[.bottom] }
      VStack(alignment: .leading, spacing: 2) {
        HStack(alignment: .firstTextBaseline, spacing: Space.xs) {
          Text(verbatim: option.label).typeface(.rowTitle).foregroundStyle(Palette.ink)
          if recommended {
            Text(verbatim: "Recommended")
              .typeface(.meta)
              .foregroundStyle(Palette.inkSecondary)
          }
        }
        if let detail = option.detail {
          Text(verbatim: detail)
            .typeface(.meta)
            .foregroundStyle(Palette.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      .multilineTextAlignment(.leading)
      Spacer(minLength: 0)
    }
    .padding(.horizontal, Space.m)
    .padding(.vertical, Space.s)
    .frame(minHeight: Size.touchTarget)
    .background(picked ? Palette.fill : .clear, in: shape)
    .overlay(
      shape.strokeBorder(picked ? Palette.ink : Palette.hairline, lineWidth: 1 / scale)
    )
    .contentShape(shape)
  }
}

/// A person's words behind the warm solid rule: what they type is theirs.
@available(macOS 26, *)
struct InlineNoteView: View {
  var note: AgentSurface.InlineNote
  @Binding var text: String

  var body: some View {
    VoiceRule(.yours) {
      TextField(text: $text, prompt: Text(verbatim: note.label), axis: .vertical) {
        Text(verbatim: note.label)
      }
      .textFieldStyle(.plain)
      .typeface(.body)
      .lineLimit(1...4)
    }
    .padding(.vertical, Space.xs)
  }
}
