// A decision an agent sends as data and an app draws with this package's
// parts: the schema-1 document of docs/agent-ui-catalog.md. Its grammar is
// A2UI v0.9's (a flat list of components that name their children by id,
// `{"path": …}` bindings into a data model, `action.event` on a press); the
// catalog is Polli's. Nothing in a document runs: no field is markup, script
// or a URL to open, and an unknown component or property is refused, never
// skipped.

import Foundation

@available(macOS 26, *)
public struct AgentSurface: Hashable, Sendable {
  /// The document version this package reads.
  public static let schema = 1
  /// What a document names in `catalogId`.
  public static let catalogId =
    "https://github.com/polli-labs/polli-design/blob/main/docs/agent-ui-catalog.md"
  /// A document holds at most this many components, the root included.
  public static let componentLimit = 32

  public var id: String
  public var decision: Decision
  /// Every component but the root, by id.
  public var parts: [String: Part]
  /// What the inputs write and the actions read.
  public var data: JSONValue

  /// The root: one question, the picture behind it, then the answer.
  public struct Decision: Hashable, Sendable {
    public var ask: String
    /// Ids of the parts that draw the state, above the ask.
    public var exhibit: [String]
    /// Ids of the inputs and, last, the action bar, below the ask.
    public var children: [String]
    /// Who raised it: "Dream", "GPU browser-checks lane".
    public var origin: String
    /// `theirs` for an agent, `yours` for a person.
    public var voice: Voice
    public var raised: Date?
    /// An id that proves it, set in mono.
    public var proof: String?
  }

  public enum Part: Hashable, Sendable {
    case liveProbe(LiveProbe)
    case moveDiff(MoveDiff)
    case hostMatrix(HostMatrix)
    case highlightedText(HighlightedText)
    case choiceGroup(ChoiceGroup)
    case multiChecklist(MultiChecklist)
    case inlineNote(InlineNote)
    case actionBar(ActionBar)

    /// The parts a document can name, as it names them.
    public static let names = [
      "LiveProbe", "MoveDiff", "HostMatrix", "HighlightedText", "ChoiceGroup", "MultiChecklist",
      "InlineNote", "ActionBar",
    ]

    public var name: String {
      switch self {
      case .liveProbe: "LiveProbe"
      case .moveDiff: "MoveDiff"
      case .hostMatrix: "HostMatrix"
      case .highlightedText: "HighlightedText"
      case .choiceGroup: "ChoiceGroup"
      case .multiChecklist: "MultiChecklist"
      case .inlineNote: "InlineNote"
      case .actionBar: "ActionBar"
      }
    }

    /// Parts that draw state go in the exhibit; inputs and the action bar
    /// go below the ask.
    public var isExhibit: Bool {
      switch self {
      case .liveProbe, .moveDiff, .hostMatrix, .highlightedText: true
      case .choiceGroup, .multiChecklist, .inlineNote, .actionBar: false
      }
    }
  }

  /// One check of one thing, as last observed.
  public struct LiveProbe: Hashable, Sendable {
    public enum State: String, Hashable, Sendable, CaseIterable {
      /// It ran and passed: a solid dot.
      case ok
      /// It ran and failed: a hollow ring, the reading says how.
      case failed
      /// It couldn't run (busy, asleep, offline): the row dims.
      case unavailable
    }

    /// What was probed: "worm · RTX 3090".
    public var subject: String
    /// The check: "WebGL shader and readback".
    public var check: String
    public var state: State
    /// The result in a few words: "ANGLE on Vulkan", "9.4 of 11 GB in use".
    public var reading: String?
    /// A measured change, drawn as a `ReceiptTrack` row.
    public var metric: MetricDelta?
    public var observed: Date?
    public var proof: String?
  }

  /// Text leaving one place for another: struck where it was, washed where
  /// it lands.
  public struct MoveDiff: Hashable, Sendable {
    public var from: String
    public var to: String
    public var lines: [String]
    /// What lands, when it is not the same text: a rule that becomes a check.
    public var becomes: [String]?
  }

  /// Hosts down, facts across. A cell that differs from what most hosts
  /// show in its column stands out; nothing else does.
  public struct HostMatrix: Hashable, Sendable {
    public struct Row: Hashable, Sendable {
      public var host: String
      /// One per column; nil where the host has no value.
      public var cells: [String?]
      /// An asleep host's row dims.
      public var asleep: Bool
    }

    public var columns: [String]
    public var rows: [Row]

    /// `differs[row][column]`: the cell isn't the value most rows hold in
    /// its column. A column with no single most common value marks nothing.
    public var differs: [[Bool]] {
      // Per column, the one most common cell (a missing value counts as a
      // value), or none when two or more tie.
      let modes = columns.indices.map { column -> [String?] in
        var counts: [String?: Int] = [:]
        for row in rows where row.cells.indices.contains(column) {
          counts[row.cells[column], default: 0] += 1
        }
        let top = counts.values.max() ?? 0
        let leaders = counts.filter { $0.value == top }.map(\.key)
        return leaders.count == 1 ? leaders : []
      }
      return rows.map { row in
        columns.indices.map { column in
          guard let mode = modes[column].first, row.cells.indices.contains(column) else {
            return false
          }
          return row.cells[column] != mode
        }
      }
    }
  }

  /// A passage in the voices that wrote it: Grain's three states.
  public struct HighlightedText: Hashable, Sendable {
    public struct Span: Hashable, Sendable {
      public var text: String
      public var voice: Voice
    }

    /// Where the passage is from: "AGENTS.md".
    public var source: String?
    public var spans: [Span]
  }

  /// One answer to pick.
  public struct Option: Hashable, Sendable {
    /// What the action reads; never shown.
    public var value: String
    public var label: String
    public var detail: String?
  }

  /// Pick one. `value` is the pointer the pick is written to.
  public struct ChoiceGroup: Hashable, Sendable {
    public var label: String?
    public var options: [Option]
    public var value: String
    /// The option the asker recommends; it is marked, never preselected.
    public var recommended: String?
  }

  /// Pick any. `value` is the pointer the picked values are written to.
  public struct MultiChecklist: Hashable, Sendable {
    public var label: String?
    public var items: [Option]
    public var value: String
  }

  /// A person's words, in a field. `value` is the pointer they go to.
  public struct InlineNote: Hashable, Sendable {
    /// The field's prompt: "Your wording".
    public var label: String
    public var value: String
  }

  /// Up to three answers; the first is the primary.
  public struct ActionBar: Hashable, Sendable {
    public struct Action: Hashable, Sendable {
      /// Names the state the press leaves: "Route checks to worm".
      public var label: String
      /// The event name the asker receives.
      public var name: String
      public var context: [String: Dynamic]
      /// A pointer that must hold something (not null, "", [] or false)
      /// before the action can be pressed.
      public var requires: String?
    }

    /// An action bar holds at most this many.
    public static let limit = 3

    public var actions: [Action]
  }

  /// A context value: written into the document, or read from the data
  /// model when the action is pressed.
  public enum Dynamic: Hashable, Sendable {
    case literal(JSONValue)
    case path(String)
  }

  /// Why a document can't be drawn: one line per problem, each naming
  /// where it is.
  public struct Invalid: Error, Hashable, Sendable, CustomStringConvertible {
    public var problems: [String]
    public var description: String { problems.joined(separator: "\n") }
  }
}

// MARK: - Reading a document

@available(macOS 26, *)
extension AgentSurface {
  /// Reads a document from its JSON bytes.
  public init(json: Data) throws(Invalid) {
    let document: JSONValue
    do {
      document = try JSONDecoder().decode(JSONValue.self, from: json)
    } catch {
      throw Invalid(problems: ["not JSON: \(error.localizedDescription)"])
    }
    try self.init(document)
  }

  /// Reads a document, refusing it with every problem found when any part
  /// of it is outside the catalog.
  public init(_ document: JSONValue) throws(Invalid) {
    let problems = Problems()
    guard let object = document.object else {
      throw Invalid(problems: ["the document must be a JSON object"])
    }
    var top = Fields(object, at: "document", problems)
    let schema = top.raw("schema")
    if schema != .number(Double(Self.schema)) {
      problems.add("document: \"schema\" must be \(Self.schema)")
    }
    let id = top.string("surfaceId") ?? ""
    if let catalog = top.string("catalogId"), catalog != Self.catalogId {
      problems.add("document: \"catalogId\" must be \"\(Self.catalogId)\"")
    }
    let data = top.raw("data") ?? .object([:])
    if data.object == nil { problems.add("document: \"data\" must be an object") }
    let list = top.raw("components")?.array ?? []
    if list.isEmpty { problems.add("document: \"components\" must be a non-empty array") }
    if list.count > Self.componentLimit {
      problems.add("document: at most \(Self.componentLimit) components, found \(list.count)")
    }
    top.finish()

    var decision: Decision?
    var parts: [String: Part] = [:]
    var order: [String] = []
    var ids: Set<String> = []
    for (index, entry) in list.enumerated() {
      guard let fields = entry.object else {
        problems.add("components[\(index)]: must be an object")
        continue
      }
      let componentId = fields["id"]?.string ?? ""
      let name = fields["component"]?.string ?? ""
      var reader = Fields(fields, at: "\"\(componentId)\" (\(name))", problems)
      _ = reader.raw("id")
      _ = reader.raw("component")
      if componentId.isEmpty {
        problems.add("components[\(index)]: \"id\" must be a non-empty string")
        continue
      }
      if !ids.insert(componentId).inserted {
        problems.add("components[\(index)]: id \"\(componentId)\" is used twice")
        continue
      }
      if componentId == "root" {
        if name != "Decision" {
          problems.add("\"root\" must be a Decision, not \(name.isEmpty ? "nothing" : name)")
          continue
        }
        decision = Self.decision(&reader)
      } else if name == "Decision" {
        problems.add("\"\(componentId)\": only the root is a Decision")
        continue
      } else if let part = Self.part(name, &reader) {
        parts[componentId] = part
        order.append(componentId)
      } else {
        let known = (["Decision"] + Part.names).joined(separator: ", ")
        problems.add("\"\(componentId)\": \"\(name)\" is not in the catalog (\(known))")
        continue
      }
      reader.finish()
    }

    if let decision {
      Self.check(decision, parts: parts, order: order, data: data, problems)
    } else if !list.isEmpty {
      problems.add("document: no component has id \"root\"")
    }
    guard problems.lines.isEmpty, let decision else { throw Invalid(problems: problems.lines) }
    self.init(id: id, decision: decision, parts: parts, data: data)
  }

  private static func decision(_ f: inout Fields) -> Decision {
    let voice = f.choice("voice", Voice.allCases.filter { $0 != .open }, \.name) ?? .theirs
    return Decision(
      ask: f.string("ask") ?? "", exhibit: f.ids("exhibit"), children: f.ids("children"),
      origin: f.string("origin") ?? "", voice: voice, raised: f.date("raised"),
      proof: f.string("proof", required: false))
  }

  private static func part(_ name: String, _ f: inout Fields) -> Part? {
    switch name {
    case "LiveProbe":
      return .liveProbe(
        LiveProbe(
          subject: f.string("subject") ?? "", check: f.string("check") ?? "",
          state: f.choice("state", LiveProbe.State.allCases, \.rawValue, required: true) ?? .ok,
          reading: f.string("reading", required: false), metric: f.metric("metric"),
          observed: f.date("observed"), proof: f.string("proof", required: false)))
    case "MoveDiff":
      return .moveDiff(
        MoveDiff(
          from: f.string("from") ?? "", to: f.string("to") ?? "", lines: f.strings("lines") ?? [],
          becomes: f.strings("becomes", required: false)))
    case "HostMatrix":
      let columns = f.strings("columns") ?? []
      let rows = f.objects("rows").map { row in
        var r = row
        let cells = r.cells("cells", count: columns.count)
        let host = HostMatrix.Row(
          host: r.string("host") ?? "", cells: cells, asleep: r.bool("asleep") ?? false)
        r.finish()
        return host
      }
      return .hostMatrix(HostMatrix(columns: columns, rows: rows))
    case "HighlightedText":
      let source = f.string("source", required: false)
      let spans = f.objects("spans").map { span in
        var s = span
        let text = s.string("text") ?? ""
        let voice = s.choice("voice", Voice.allCases, \.name, required: true) ?? .theirs
        s.finish()
        return HighlightedText.Span(text: text, voice: voice)
      }
      return .highlightedText(HighlightedText(source: source, spans: spans))
    case "ChoiceGroup":
      return .choiceGroup(
        ChoiceGroup(
          label: f.string("label", required: false), options: f.options("options"),
          value: f.binding("value") ?? "", recommended: f.string("recommended", required: false)))
    case "MultiChecklist":
      return .multiChecklist(
        MultiChecklist(
          label: f.string("label", required: false), items: f.options("items"),
          value: f.binding("value") ?? ""))
    case "InlineNote":
      return .inlineNote(
        InlineNote(label: f.string("label") ?? "", value: f.binding("value") ?? ""))
    case "ActionBar":
      let actions = f.objects("actions").map { entry in
        var a = entry
        let label = a.string("label") ?? ""
        let requires = a.string("requires", required: false)
        if let requires, JSONValue.tokens(requires)?.isEmpty != false {
          a.problems.add("\(a.at): \"requires\" must be a JSON Pointer such as \"/note\"")
        }
        let (name, context) = a.event("action")
        a.finish()
        return ActionBar.Action(label: label, name: name, context: context, requires: requires)
      }
      return .actionBar(ActionBar(actions: actions))
    default:
      return nil
    }
  }

  /// The tree and the data model agree: every part is placed once, in the
  /// region its kind belongs to, and every input's value has its type.
  private static func check(
    _ decision: Decision, parts: [String: Part], order: [String], data: JSONValue,
    _ problems: Problems
  ) {
    let placed = decision.exhibit + decision.children
    var seen: Set<String> = []
    for id in placed {
      if !seen.insert(id).inserted { problems.add("\"root\": \"\(id)\" is placed twice") }
      if parts[id] == nil { problems.add("\"root\": no component has id \"\(id)\"") }
    }
    for id in order where !seen.contains(id) {
      problems.add("\"\(id)\": not placed in the root's exhibit or children")
    }
    if decision.exhibit.isEmpty {
      problems.add("\"root\": \"exhibit\" must name at least one part; a decision shows its state")
    }
    for id in decision.exhibit {
      if let part = parts[id], !part.isExhibit {
        problems.add("\"\(id)\": a \(part.name) goes in \"children\", not the exhibit")
      }
    }
    for id in decision.children {
      if let part = parts[id], part.isExhibit {
        problems.add("\"\(id)\": a \(part.name) goes in the exhibit, not \"children\"")
      }
    }
    let bars = decision.children.filter { if case .actionBar = parts[$0] { true } else { false } }
    if bars.count != 1 || decision.children.last != bars.first {
      problems.add("\"root\": \"children\" must end with the one ActionBar")
    }

    for id in order {
      guard let part = parts[id] else { continue }
      let at = "\"\(id)\" (\(part.name))"
      switch part {
      case .liveProbe(let probe):
        if let metric = probe.metric, !metric.before.isFinite || !metric.after.isFinite {
          problems.add("\(at): \"metric\" values must be numbers")
        }
      case .moveDiff(let move):
        if move.lines.isEmpty { problems.add("\(at): \"lines\" must not be empty") }
      case .hostMatrix(let matrix):
        if matrix.columns.isEmpty || matrix.rows.isEmpty {
          problems.add("\(at): needs at least one column and one row")
        }
      case .highlightedText(let text):
        if text.spans.isEmpty { problems.add("\(at): \"spans\" must not be empty") }
      case .choiceGroup(let group):
        checkOptions(group.options, at: at, least: 2, problems)
        if let recommended = group.recommended,
          !group.options.contains(where: { $0.value == recommended })
        {
          problems.add("\(at): \"recommended\" must be one of its options' values")
        }
        switch data.value(at: group.value) {
        case nil, .null: break
        case .string(let value) where group.options.contains { $0.value == value }: break
        default: problems.add("\(at): data at \(group.value) must be one of its options' values")
        }
      case .multiChecklist(let list):
        checkOptions(list.items, at: at, least: 1, problems)
        switch data.value(at: list.value) {
        case nil, .null: break
        case .array(let values)
        where values.allSatisfy({ v in list.items.contains { .string($0.value) == v } }):
          break
        default: problems.add("\(at): data at \(list.value) must be an array of its items' values")
        }
      case .inlineNote(let note):
        switch data.value(at: note.value) {
        case nil, .null, .string: break
        default: problems.add("\(at): data at \(note.value) must be a string")
        }
      case .actionBar(let bar):
        if bar.actions.isEmpty || bar.actions.count > ActionBar.limit {
          problems.add("\(at): holds 1 to \(ActionBar.limit) actions, found \(bar.actions.count)")
        }
        if Set(bar.actions.map(\.label)).count != bar.actions.count {
          problems.add("\(at): two actions share a label")
        }
      }
    }
  }

  private static func checkOptions(
    _ options: [Option], at: String, least: Int, _ problems: Problems
  ) {
    if options.count < least { problems.add("\(at): needs at least \(least) options") }
    if Set(options.map(\.value)).count != options.count {
      problems.add("\(at): two options share a value")
    }
  }
}

// MARK: - Answering

/// What a press sends back to the asker: A2UI v0.9's renderer-to-agent
/// `action` message, its context read from the data model at the press.
@available(macOS 26, *)
public struct AgentAction: Hashable, Sendable {
  public var name: String
  public var surfaceId: String
  public var sourceComponentId: String
  public var timestamp: Date
  public var context: [String: JSONValue]

  /// `{"version": "v0.9", "action": {…}}`, keys sorted.
  public var message: JSONValue {
    .object([
      "version": .string("v0.9"),
      "action": .object([
        "name": .string(name), "surfaceId": .string(surfaceId),
        "sourceComponentId": .string(sourceComponentId),
        "timestamp": .string(timestamp.formatted(.iso8601)), "context": .object(context),
      ]),
    ])
  }

  /// The message as JSON bytes.
  public var json: Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return (try? encoder.encode(message)) ?? Data()
  }
}

@available(macOS 26, *)
extension AgentSurface {
  /// Whether `action` can be pressed with `data` as it stands.
  public static func isEnabled(_ action: ActionBar.Action, data: JSONValue) -> Bool {
    guard let requires = action.requires else { return true }
    return data.value(at: requires)?.isPresent ?? false
  }

  /// The message pressing `action` on the bar `component` sends, its
  /// context read from `data`. A path with nothing at it reads null.
  public func press(
    _ action: ActionBar.Action, on component: String, data: JSONValue, at time: Date = .now
  ) -> AgentAction {
    let context = action.context.mapValues { value -> JSONValue in
      switch value {
      case .literal(let literal): literal
      case .path(let pointer): data.value(at: pointer) ?? .null
      }
    }
    return AgentAction(
      name: action.name, surfaceId: id, sourceComponentId: component, timestamp: time,
      context: context)
  }

  /// Every pointer an input writes to, by the input's id.
  public var bindings: [String: String] {
    parts.compactMapValues { part in
      switch part {
      case .choiceGroup(let group): group.value
      case .multiChecklist(let list): list.value
      case .inlineNote(let note): note.value
      default: nil
      }
    }
  }
}

// MARK: - Fields

@available(macOS 26, *)
extension Voice {
  /// Its name in a document: `yours`, `theirs`, `open`.
  public var name: String {
    switch self {
    case .yours: "yours"
    case .theirs: "theirs"
    case .open: "open"
    }
  }
}

private final class Problems {
  var lines: [String] = []
  func add(_ line: String) { lines.append(line) }
}

/// One JSON object being read: each read marks its key, so `finish` can
/// refuse what no read asked for.
@available(macOS 26, *)
private struct Fields {
  let object: [String: JSONValue]
  let at: String
  let problems: Problems
  private var read: Set<String> = []

  init(_ object: [String: JSONValue], at: String, _ problems: Problems) {
    self.object = object
    self.at = at
    self.problems = problems
  }

  /// The value, with JSON null read as absent.
  mutating func raw(_ key: String) -> JSONValue? {
    read.insert(key)
    guard let value = object[key], value != .null else { return nil }
    return value
  }

  private func missing(_ key: String, _ what: String) {
    problems.add("\(at): \"\(key)\" must be \(what)")
  }

  mutating func string(_ key: String, required: Bool = true) -> String? {
    switch raw(key) {
    case .string(let value) where !value.isEmpty: return value
    case nil where !required: return nil
    default:
      missing(key, "a non-empty string")
      return nil
    }
  }

  mutating func strings(_ key: String, required: Bool = true) -> [String]? {
    switch raw(key) {
    case nil where !required: return nil
    case .array(let values) where values.allSatisfy({ $0.string != nil }):
      return values.compactMap(\.string)
    default:
      missing(key, "an array of strings")
      return nil
    }
  }

  mutating func ids(_ key: String) -> [String] {
    strings(key, required: false) ?? []
  }

  mutating func bool(_ key: String) -> Bool? {
    switch raw(key) {
    case nil: return nil
    case .bool(let value): return value
    default:
      missing(key, "true or false")
      return nil
    }
  }

  mutating func date(_ key: String) -> Date? {
    guard let value = raw(key) else { return nil }
    let text = value.string ?? ""
    if let date = try? Date(text, strategy: .iso8601) { return date }
    if let date = try? Date(
      text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    {
      return date
    }
    missing(key, "an ISO 8601 time such as \"2026-12-07T22:45:00Z\"")
    return nil
  }

  mutating func choice<T>(
    _ key: String, _ cases: [T], _ name: (T) -> String, required: Bool = false
  ) -> T? {
    let value = raw(key)
    if value == nil, !required { return nil }
    if let text = value?.string, let match = cases.first(where: { name($0) == text }) {
      return match
    }
    missing(key, "one of " + cases.map(name).joined(separator: ", "))
    return nil
  }

  /// A `{"path": "/pointer"}` binding, the only way an input names its value.
  mutating func binding(_ key: String) -> String? {
    if let object = raw(key)?.object, object.count == 1, let pointer = object["path"]?.string,
      JSONValue.tokens(pointer)?.isEmpty == false
    {
      return pointer
    }
    missing(key, "a binding such as {\"path\": \"/choice\"}")
    return nil
  }

  mutating func objects(_ key: String) -> [Fields] {
    guard let values = raw(key)?.array, values.allSatisfy({ $0.object != nil }) else {
      missing(key, "an array of objects")
      return []
    }
    return values.enumerated().map { index, value in
      Fields(value.object ?? [:], at: "\(at) \(key)[\(index)]", problems)
    }
  }

  mutating func options(_ key: String) -> [AgentSurface.Option] {
    objects(key).map { entry in
      var o = entry
      let option = AgentSurface.Option(
        value: o.string("value") ?? "", label: o.string("label") ?? "",
        detail: o.string("detail", required: false))
      o.finish()
      return option
    }
  }

  mutating func cells(_ key: String, count: Int) -> [String?] {
    guard let values = raw(key)?.array, values.count == count,
      values.allSatisfy({ $0 == .null || $0.string != nil })
    else {
      missing(key, "\(count) strings or nulls, one per column")
      return Array(repeating: nil, count: count)
    }
    return values.map(\.string)
  }

  mutating func metric(_ key: String) -> MetricDelta? {
    guard let value = raw(key) else { return nil }
    guard let object = value.object else {
      missing(key, "an object")
      return nil
    }
    var m = Fields(object, at: "\(at) \(key)", problems)
    let label = m.string("label") ?? ""
    let units: [(String, MetricDelta.Unit)] = [
      ("bytes", .bytes), ("seconds", .seconds), ("count", .count), ("percent", .percent),
    ]
    let unit = m.choice("unit", units, { $0.0 }, required: true)?.1 ?? .count
    let before = m.number("before")
    let after = m.number("after")
    m.finish()
    guard let before, let after else { return nil }
    return MetricDelta(label, before: before, after: after, unit: unit)
  }

  mutating func number(_ key: String) -> Double? {
    if case .number(let value) = raw(key) { return value }
    missing(key, "a number")
    return nil
  }

  /// A2UI's `{"event": {"name": …, "context": {…}}}`.
  mutating func event(_ key: String) -> (String, [String: AgentSurface.Dynamic]) {
    guard let action = raw(key)?.object, action.keys.sorted() == ["event"],
      let event = action["event"]?.object
    else {
      missing(key, "{\"event\": {\"name\": …, \"context\": {…}}}")
      return ("", [:])
    }
    var e = Fields(event, at: "\(at) \(key).event", problems)
    let name = e.string("name") ?? ""
    let context = (e.raw("context")?.object ?? [:]).mapValues { value -> AgentSurface.Dynamic in
      if let object = value.object, object.count == 1, let pointer = object["path"]?.string {
        if JSONValue.tokens(pointer) == nil {
          problems.add("\(at): context path \"\(pointer)\" must start with \"/\"")
        }
        return .path(pointer)
      }
      return .literal(value)
    }
    e.finish()
    return (name, context)
  }

  /// Refuses every key no read asked for: a typo is an error, not a no-op.
  func finish() {
    for key in object.keys.sorted() where !read.contains(key) {
      problems.add("\(at): \"\(key)\" is not a property of this component")
    }
  }
}
