// The schema-1 catalog: the example documents read, every way a document can
// leave the catalog is refused with a line that names where, and a press
// sends A2UI's action message with its context read at the press.

import Foundation
import Testing

@testable import PolliDesign

/// The documents in docs/agent-ui, which the spec and the specimen use too.
@available(macOS 26, *)
enum CatalogExamples {
  static let directory = URL(filePath: #filePath).deletingLastPathComponent()
    .appending(path: "../../docs/agent-ui").standardized

  static func all() throws -> [(String, AgentSurface)] {
    let files = try FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil
    )
    .filter { $0.pathExtension == "json" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
    return try files.map { file in
      (
        file.deletingPathExtension().lastPathComponent,
        try AgentSurface(json: Data(contentsOf: file))
      )
    }
  }

  static func document(_ name: String) throws -> JSONValue {
    try JSONDecoder().decode(
      JSONValue.self, from: Data(contentsOf: directory.appending(path: "\(name).json")))
  }
}

/// The smallest document the catalog accepts, to break one piece at a time.
@available(macOS 26, *)
private func minimal(
  _ change: (inout [String: JSONValue], inout [[String: JSONValue]]) -> Void = { _, _ in }
) -> JSONValue {
  var top: [String: JSONValue] = [
    "schema": .number(1), "surfaceId": .string("s"),
    "catalogId": .string(AgentSurface.catalogId), "data": .object([:]),
  ]
  var components: [[String: JSONValue]] = [
    [
      "id": .string("root"), "component": .string("Decision"), "ask": .string("Ship it?"),
      "exhibit": .array([.string("probe")]), "children": .array([.string("bar")]),
      "origin": .string("Dream"),
    ],
    [
      "id": .string("probe"), "component": .string("LiveProbe"), "subject": .string("blade"),
      "check": .string("Build"), "state": .string("ok"),
    ],
    [
      "id": .string("bar"), "component": .string("ActionBar"),
      "actions": .array([
        .object([
          "label": .string("Ship"),
          "action": .object(["event": .object(["name": .string("ship")])]),
        ])
      ]),
    ],
  ]
  change(&top, &components)
  top["components"] = .array(components.map(JSONValue.object))
  return .object(top)
}

@available(macOS 26, *)
private func problems(_ document: JSONValue) -> [String] {
  do {
    _ = try AgentSurface(document)
    return []
  } catch {
    return error.problems
  }
}

@available(macOS 26, *)
@Test func everyExampleReadsAndTogetherTheyUseTheWholeCatalog() throws {
  let examples = try CatalogExamples.all()
  #expect(
    examples.map(\.0) == [
      "dream-prompt-debt", "gpu-browser-checks", "grain-seam", "rex-skill-owner",
    ])
  let used = Set(examples.flatMap { $0.1.parts.values.map(\.name) })
  #expect(used == Set(AgentSurface.Part.names))
}

@available(macOS 26, *)
@Test func theMinimalDocumentReads() throws {
  let surface = try AgentSurface(minimal())
  #expect(surface.id == "s")
  #expect(surface.decision.voice == .theirs)
  #expect(surface.decision.exhibit == ["probe"])
}

@available(macOS 26, *)
@Test func aDocumentOutsideTheCatalogIsRefusedWithWhere() {
  let cases: [(String, JSONValue)] = [
    (
      "document: \"schema\" must be 1",
      minimal { top, _ in top["schema"] = .number(2) }
    ),
    (
      "document: \"catalogId\" must be",
      minimal { top, _ in top["catalogId"] = .string("https://a2ui.org/basic") }
    ),
    (
      "\"probe\": \"Chart\" is not in the catalog",
      minimal { _, c in c[1]["component"] = .string("Chart") }
    ),
    (
      "\"probe\" (LiveProbe): \"stat\" is not a property of this component",
      minimal { _, c in c[1]["stat"] = .string("ok") }
    ),
    (
      "\"probe\" (LiveProbe): \"state\" must be one of ok, failed, unavailable",
      minimal { _, c in c[1]["state"] = .string("green") }
    ),
    (
      "document: no component has id \"root\"",
      minimal { _, c in c[0]["id"] = .string("top") }
    ),
    (
      "\"root\" must be a Decision",
      minimal { _, c in c[0]["component"] = .string("LiveProbe") }
    ),
    (
      "components[2]: id \"probe\" is used twice",
      minimal { _, c in c[2]["id"] = .string("probe") }
    ),
    (
      "\"root\": \"exhibit\" must name at least one part",
      minimal { _, c in c[0]["exhibit"] = .array([]) }
    ),
    (
      "\"probe\": not placed in the root's exhibit or children",
      minimal { _, c in c[0]["exhibit"] = .array([]) }
    ),
    (
      "\"root\": no component has id \"ghost\"",
      minimal { _, c in c[0]["children"] = .array([.string("ghost"), .string("bar")]) }
    ),
    (
      "\"root\": \"children\" must end with the one ActionBar",
      minimal { _, c in c[0]["children"] = .array([]) }
    ),
    (
      "\"bar\": a ActionBar goes in \"children\", not the exhibit",
      minimal { _, c in
        c[0]["exhibit"] = .array([.string("probe"), .string("bar")])
        c[0]["children"] = .array([])
      }
    ),
    (
      "\"note\": a InlineNote goes in \"children\", not the exhibit",
      minimal { _, c in
        c.append([
          "id": .string("note"), "component": .string("InlineNote"), "label": .string("Why"),
          "value": .object(["path": .string("/note")]),
        ])
        c[0]["exhibit"] = .array([.string("probe"), .string("note")])
      }
    ),
    (
      "\"note\" (InlineNote): \"value\" must be a binding such as {\"path\": \"/choice\"}",
      minimal { _, c in
        c.append([
          "id": .string("note"), "component": .string("InlineNote"), "label": .string("Why"),
          "value": .string("/note"),
        ])
        c[0]["children"] = .array([.string("note"), .string("bar")])
      }
    ),
    (
      "\"pick\" (ChoiceGroup): data at /pick must be one of its options' values",
      minimal { top, c in
        c.append([
          "id": .string("pick"), "component": .string("ChoiceGroup"),
          "options": .array([
            .object(["value": .string("a"), "label": .string("A")]),
            .object(["value": .string("b"), "label": .string("B")]),
          ]),
          "value": .object(["path": .string("/pick")]),
        ])
        c[0]["children"] = .array([.string("pick"), .string("bar")])
        top["data"] = .object(["pick": .string("c")])
      }
    ),
    (
      "\"bar\" (ActionBar): holds 1 to 3 actions, found 4",
      minimal { _, c in
        c[2]["actions"] = .array(
          (1...4).map { n in
            .object([
              "label": .string("Act \(n)"),
              "action": .object(["event": .object(["name": .string("act")])]),
            ])
          })
      }
    ),
    (
      "\"m\" (HostMatrix) rows[0]: \"cells\" must be 2 strings or nulls, one per column",
      minimal { _, c in
        c.append([
          "id": .string("m"), "component": .string("HostMatrix"),
          "columns": .array([.string("rex"), .string("Skill")]),
          "rows": .array([
            .object(["host": .string("worm"), "cells": .array([.string("1.0.1")])])
          ]),
        ])
        c[0]["exhibit"] = .array([.string("probe"), .string("m")])
      }
    ),
    (
      "document: at most 32 components, found 33",
      minimal { _, c in
        for n in 0..<30 {
          c.append([
            "id": .string("p\(n)"), "component": .string("LiveProbe"), "subject": .string("h"),
            "check": .string("c"), "state": .string("ok"),
          ])
        }
      }
    ),
  ]
  for (expected, document) in cases {
    let found = problems(document)
    #expect(found.contains { $0.hasPrefix(expected) }, "\(expected) not in \(found)")
  }
}

@available(macOS 26, *)
@Test func pointersReadAndWriteLikeRFC6901() {
  var data = JSONValue.object([
    "a/b": .number(1), "m~n": .number(2), "list": .array([.string("x"), .string("y")]),
  ])
  #expect(data.value(at: "/a~1b") == .number(1))
  #expect(data.value(at: "/m~0n") == .number(2))
  #expect(data.value(at: "/list/1") == .string("y"))
  #expect(data.value(at: "/list/2") == nil)
  #expect(data.value(at: "") == data)
  #expect(data.value(at: "list") == nil)
  let made = data.set(.string("on"), at: "/deep/er")
  #expect(made && data.value(at: "/deep/er") == .string("on"))
  let before = data
  let pastTheEnd = data.set(.null, at: "/list/7")
  let throughANumber = data.set(.null, at: "/a~1b/c")
  #expect(!pastTheEnd && !throughANumber && data == before)
}

@available(macOS 26, *)
@Test func aPressSendsA2UIActionWithItsContextReadNow() throws {
  let surface = try AgentSurface(CatalogExamples.document("gpu-browser-checks"))
  guard case .actionBar(let bar) = surface.parts["answer"] else {
    Issue.record("no action bar")
    return
  }
  let action = bar.actions[0]
  #expect(!AgentSurface.isEnabled(action, data: surface.data))
  var data = surface.data
  data.set(.string("worm"), at: "/route")
  #expect(AgentSurface.isEnabled(action, data: data))

  let time = Date(timeIntervalSince1970: 1_765_150_000)
  let sent = surface.press(action, on: "answer", data: data, at: time)
  #expect(sent.context == ["host": .string("worm"), "issue": .string("PL-1395")])
  let json = String(decoding: sent.json, as: UTF8.self)
  #expect(
    json
      == #"{"action":{"context":{"host":"worm","issue":"PL-1395"},"name":"route_gpu_browser_checks","#
      + #""sourceComponentId":"answer","surfaceId":"pl-1395-gpu-browser-checks","#
      + #""timestamp":"2025-12-07T23:26:40Z"},"version":"v0.9"}"#)
  // A path with nothing at it reads null.
  #expect(surface.press(action, on: "answer", data: .object([:])).context["host"] == .null)
}

@available(macOS 26, *)
@Test func requiresMeansSomethingIsThere() {
  let action = AgentSurface.ActionBar.Action(
    label: "Use it", name: "use", context: [:], requires: "/v")
  for (value, enabled) in [
    (JSONValue.null, false), (.string(""), false), (.array([]), false), (.bool(false), false),
    (.string("x"), true), (.array([.string("a")]), true), (.number(0), true),
  ] {
    #expect(AgentSurface.isEnabled(action, data: .object(["v": value])) == enabled)
  }
  #expect(!AgentSurface.isEnabled(action, data: .object([:])))
}

@available(macOS 26, *)
@Test func aMatrixMarksWhatMostHostsDontShow() throws {
  let surface = try AgentSurface(CatalogExamples.document("rex-skill-owner"))
  guard case .hostMatrix(let matrix) = surface.parts["hosts"] else {
    Issue.record("no matrix")
    return
  }
  // carbon and mba install rex in ~/.local/bin; the three Linux hosts in /usr/bin.
  #expect(matrix.differs.map { $0[1] } == [true, true, false, false, false])
  #expect(matrix.differs.allSatisfy { !$0[0] && !$0[2] && !$0[3] })

  let tie = AgentSurface.HostMatrix(
    columns: ["v"],
    rows: [
      .init(host: "a", cells: ["1"], asleep: false), .init(host: "b", cells: ["2"], asleep: false),
    ])
  #expect(tie.differs == [[false], [false]])
  let gap = AgentSurface.HostMatrix(
    columns: ["v"],
    rows: [
      .init(host: "a", cells: ["1"], asleep: false), .init(host: "b", cells: ["1"], asleep: false),
      .init(host: "c", cells: [nil], asleep: false),
    ])
  #expect(gap.differs == [[false], [false], [true]])
}

@available(macOS 26, *)
@Test func aNewerDocumentKeepsWhatThePersonWrote() {
  let mine = JSONValue.object(["note": .string("mine"), "pick": .string("b")])
  let next = JSONValue.object(["note": .string(""), "pick": .string("a"), "new": .bool(true)])
  #expect(
    AgentSurfaceView.carry(["/note"], from: mine, into: next)
      == .object(["note": .string("mine"), "pick": .string("a"), "new": .bool(true)]))
}

@available(macOS 26, *)
@Test func aProbeFootnoteSaysWhenAndWhat() {
  let now = Date(timeIntervalSince1970: 1_765_150_000)
  let probe = AgentSurface.LiveProbe(
    subject: "worm · RTX 3090", check: "WebGL", state: .ok, reading: nil, metric: nil,
    observed: now.addingTimeInterval(-240), proof: "PL-1395")
  #expect(
    LiveProbeView.footnote(probe, now: now, locale: Locale(identifier: "en_US"))
      == "Observed 4 min. ago · PL-1395")
}

@available(macOS 26, *)
@Test func everyComponentIsInTheSpecTable() throws {
  let spec = try String(
    contentsOf: CatalogExamples.directory.appending(path: "../agent-ui-catalog.md").standardized,
    encoding: .utf8)
  // The table under "## Components": rows whose first cell is a name in backticks.
  let lines = spec.split(separator: "\n", omittingEmptySubsequences: false)
  let start = try #require(lines.firstIndex(of: "## Components"))
  let section = lines[(start + 1)...].prefix { !$0.hasPrefix("## ") }
  let names = section.filter { $0.hasPrefix("| `") }
    .compactMap { $0.split(separator: "`").dropFirst().first.map(String.init) }
  #expect(names == ["Decision"] + AgentSurface.Part.names)
}
