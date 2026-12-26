import Foundation
import Testing

@testable import FlightRecorder

@Test func surfaceUsageHasOnlyTheContractFields() throws {
  let event = try #require(
    SurfaceUsage(app: .comb, version: "1.2.3", surface: .knowledge, action: .view, ts: 42))
  let json = try #require(
    JSONSerialization.jsonObject(with: JSONEncoder().encode(event)) as? [String: Any])
  #expect(Set(json.keys) == ["schema", "ts", "app", "version", "surface", "action"])
  #expect(json["schema"] as? Int == 1)
  #expect(json["ts"] as? Int64 == 42)
  #expect(json["surface"] as? String == "knowledge")
}

@Test func surfaceUsageRefusesContentInEveryStringField() {
  for text in ["", "my prompt", "/Users/caleb", "host.local", "Knowledge", "runs\n", "a-title"] {
    #expect(SurfaceUsage(app: text, version: "1", surface: "runs", action: "view") == nil)
    #expect(SurfaceUsage(app: "comb", version: "1", surface: text, action: "view") == nil)
    #expect(SurfaceUsage(app: "comb", version: "1", surface: "runs", action: text) == nil)
    #expect(SurfaceUsage(app: "comb", version: text, surface: "runs", action: "view") == nil)
  }
  for version in ["1..2", ".1", "1.", "1.2.3.4.5", "１２", "123456789", "1-beta"] {
    #expect(SurfaceUsage(app: .desk, version: version, surface: .today, action: .open) == nil)
  }
  for app in SurfaceUsage.App.allCases {
    for surface in SurfaceUsage.Surface.allCases {
      for action in SurfaceUsage.Action.allCases {
        #expect(SurfaceUsage(app: app, version: "0.1.0", surface: surface, action: action) != nil)
      }
    }
  }
}

@MainActor @Test func surfaceUsageWritesOffActorAndHonorsOptOut() async throws {
  let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: directory) }
  let log = SurfaceUsageLog(directory: directory, enabled: false)
  let event = try #require(
    SurfaceUsage(app: .polytop, version: "1", surface: .runs, action: .open))
  #expect(!log.record(event))
  await log.drain()
  #expect(!FileManager.default.fileExists(atPath: directory.path))
  log.enabled = true
  #expect(log.record(event))
  await log.drain()
  let file = directory.appending(path: "surface-usage.jsonl")
  let data = try Data(contentsOf: file)
  #expect(data.split(separator: 0x0A).count == 1)
  let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
  #expect(attributes[.posixPermissions] as? Int == 0o600)
  log.enabled = false
  #expect(!log.record(event))
  await log.drain()
  #expect(try Data(contentsOf: file) == data)
}

@Test func surfaceVocabularyCoversTheAdoptingApps() {
  let sections = [
    "desk": ["fleet", "runs", "context", "library"],
    "comb": ["today", "instructions", "since", "upkeep", "decided", "host"],
    "polytop": ["resources", "machines", "agents", "usage", "messages", "effects"],
  ]
  for (app, surfaces) in sections {
    for surface in surfaces {
      #expect(SurfaceUsage(app: app, version: "1", surface: surface, action: "view") != nil)
      #expect(
        SurfaceUsage(app: app, version: "1", surface: surface.uppercased(), action: "view") == nil)
    }
  }
  // Today is the canonical slug for Comb's Needs You alias, not open text.
  #expect(SurfaceUsage(app: "comb", version: "1", surface: "needs-you", action: "view") == nil)
}
