import Dispatch
import Foundation
import os

/// A closed vocabulary: never pass UI content to the recorder.
public struct SurfaceUsage: Encodable, Sendable {
  public enum App: String, Codable, CaseIterable, Sendable {
    case comb, polytop, desk
  }

  public enum Surface: String, Codable, CaseIterable, Sendable {
    case prompts, today, fleet, runs, context, library, knowledge, memory, skills, usage, dream
    case settings, instructions, since, upkeep, decided, host
    case resources, machines, agents, messages, effects
  }

  public enum Action: String, Codable, CaseIterable, Sendable {
    case view, open, create, edit, copy, resolve, export, toggle
  }

  public let schema = 1
  public let ts: Int64
  public let app: App
  public let version: String
  public let surface: Surface
  public let action: Action

  /// Versions are 1–4 numeric components, each 1–8 ASCII digits. Refuse all
  /// other strings rather than risk storing content in the metadata field.
  public init?(
    app: App, version: String, surface: Surface, action: Action,
    ts: Int64 = Int64(Date().timeIntervalSince1970)
  ) {
    let parts = version.split(separator: ".", omittingEmptySubsequences: false)
    guard (1...4).contains(parts.count),
      parts.allSatisfy({ part in
        (1...8).contains(part.utf8.count) && part.utf8.allSatisfy { (48...57).contains($0) }
      })
    else { return nil }
    self.ts = ts
    self.app = app
    self.version = version
    self.surface = surface
    self.action = action
  }

  /// String adapters fail closed; an unknown slug is not a new category.
  public init?(app: String, version: String, surface: String, action: String) {
    guard let app = App(rawValue: app), let surface = Surface(rawValue: surface),
      let action = Action(rawValue: action)
    else { return nil }
    self.init(app: app, version: version, surface: surface, action: action)
  }
}

/// Local-only, best-effort receipts. No I/O runs on the caller's actor.
/// At most 128 writes may be queued; excess events are dropped.
public final class SurfaceUsageLog: Sendable {
  private struct State {
    var enabled: Bool
    var pending = 0
  }

  private let state: OSAllocatedUnfairLock<State>
  private let queue = DispatchQueue(label: "FlightRecorder.SurfaceUsage", qos: .utility)
  private let log: ReceiptLog

  public init(directory: URL, enabled: Bool = true) {
    state = OSAllocatedUnfairLock(initialState: State(enabled: enabled))
    log = ReceiptLog(directory: directory, name: "surface-usage.jsonl")
  }

  /// Disabling also drops queued events that have not started writing.
  public var enabled: Bool {
    get { state.withLock { $0.enabled } }
    set { state.withLock { $0.enabled = newValue } }
  }

  /// True means queued, not persisted. Failures never interrupt the app.
  @discardableResult
  public func record(_ event: SurfaceUsage) -> Bool {
    state.withLock { state in
      guard state.enabled, state.pending < 128 else { return false }
      state.pending += 1
      queue.async { [self] in
        if self.state.withLock({ $0.enabled }) { log.append(event) }
        self.state.withLock { $0.pending -= 1 }
      }
      return true
    }
  }

  // A barrier for deterministic tests; never blocks the main actor.
  func drain() async {
    await withCheckedContinuation { continuation in
      queue.async { continuation.resume() }
    }
  }
}
