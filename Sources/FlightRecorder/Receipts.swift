// Local receipts: one bounded JSON line per run, in the format comb's CLI
// writes to `~/.comb/state/runs.jsonl`, and cheap counters for what ran how
// often. Nothing is uploaded; no content, arguments, paths or titles.

import Foundation
import os

/// One run, as comb's `runs.jsonl` records it. Usage a platform can't read
/// is absent from the line, never zero.
public struct RunReceipt: Codable, Hashable, Sendable {
  /// Start, in epoch seconds.
  public var ts: Int64
  public var pid: Int32
  public var ppid: Int32
  public var version: String
  /// The source commit's first 12 hex characters, or `unknown`.
  public var commit: String
  /// The command-name chain (`timer.run`), never its arguments.
  public var subcmd: String
  /// `timer`, `app`, `hook` or `cli`.
  public var caller: String
  public var wallMs: UInt64
  public var userMs: UInt64?
  public var sysMs: UInt64?
  public var lockWaitMs: UInt64
  /// comb's name for it; on macOS it is the current physical footprint.
  public var maxRssKB: UInt64?
  public var bytesWritten: UInt64?
  public var bytesRead: UInt64?
  public var exitCode: UInt8

  public init(
    ts: Int64, pid: Int32, ppid: Int32, version: String, commit: String, subcmd: String,
    caller: String, wallMs: UInt64, usage: ProcessUsage?, lockWaitMs: UInt64 = 0,
    exitCode: UInt8
  ) {
    self.ts = ts
    self.pid = pid
    self.ppid = ppid
    self.version = version
    self.commit = Self.commit(commit)
    self.subcmd = subcmd
    self.caller = Self.callers.contains(caller) ? caller : "cli"
    self.wallMs = wallMs
    self.userMs = usage?.userMs
    self.sysMs = usage?.systemMs
    self.lockWaitMs = lockWaitMs
    self.maxRssKB = usage?.footprintKB
    self.bytesWritten = usage?.bytesWritten
    self.bytesRead = usage?.bytesRead
    self.exitCode = exitCode
  }

  static let callers: Set<String> = ["timer", "app", "hook", "cli"]

  static func commit(_ value: String) -> String {
    value.count >= 12 && value.allSatisfy(\.isHexDigit) ? String(value.prefix(12)) : "unknown"
  }

  enum CodingKeys: String, CodingKey {
    case ts, pid, ppid, version, commit, subcmd, caller
    case wallMs = "wall_ms"
    case userMs = "user_ms"
    case sysMs = "sys_ms"
    case lockWaitMs = "lock_wait_ms"
    case maxRssKB = "max_rss_kb"
    case bytesWritten = "bytes_written"
    case bytesRead = "bytes_read"
    case exitCode = "exit_code"
  }
}

/// When this process's run started. `receipt` measures it so far.
public struct RunStart: Sendable {
  public let instant: ContinuousClock.Instant
  public let date: Date

  public init() {
    instant = .now
    date = Date()
  }

  public func receipt(
    version: String, commit: String, subcmd: String, caller: String, lockWaitMs: UInt64 = 0,
    exitCode: UInt8
  ) -> RunReceipt {
    let wall = (ContinuousClock.now - instant) / .milliseconds(1)
    return RunReceipt(
      ts: Int64(date.timeIntervalSince1970.rounded(.down)),
      pid: ProcessInfo.processInfo.processIdentifier, ppid: getppid(), version: version,
      commit: commit, subcmd: subcmd, caller: caller, wallMs: max(UInt64(max(wall, 0)), 1),
      usage: ProcessUsage.read(), lockWaitMs: lockWaitMs, exitCode: exitCode)
  }
}

/// An append-only JSON-lines file that keeps at most two files: when the next
/// line would take `name` past `limit`, it becomes `name.1` (replacing the old
/// one) and a new file starts. Each line is one `O_APPEND` write, under the
/// directory's `runs.lock` (the lock comb's CLI takes), in a file created
/// 0600. Recording fails open: an unwritable directory, a lock busy for 100 ms
/// or a short write drops the line and returns false.
public struct ReceiptLog: Sendable {
  public var directory: URL
  public var name: String
  public var limit: Int

  public init(directory: URL, name: String = "runs.jsonl", limit: Int = 2 * 1024 * 1024) {
    self.directory = directory
    self.name = name
    self.limit = limit
  }

  var file: URL { directory.appending(path: name) }
  var previous: URL { directory.appending(path: name + ".1") }

  @discardableResult
  public func append(_ value: some Encodable) -> Bool {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard var line = try? encoder.encode(value) else { return false }
    line.append(0x0A)
    guard
      (try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true))
        != nil,
      let lock = Lock(directory.appending(path: "runs.lock"))
    else { return false }
    defer { lock.release() }
    let path = file.path(percentEncoded: false)
    if let size = (try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int,
      size + line.count > limit
    {
      guard rename(path, previous.path(percentEncoded: false)) == 0 else { return false }
    }
    let fd = open(path, O_WRONLY | O_APPEND | O_CREAT | O_CLOEXEC, 0o600)
    guard fd >= 0 else { return false }
    defer { close(fd) }
    let written = line.withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }
    return written == line.count
  }

  /// Every line that decodes, oldest first, across `name.1` and `name`.
  public func read<T: Decodable>(_ type: T.Type) -> [T] {
    let decoder = JSONDecoder()
    return [previous, file].flatMap { url -> [T] in
      guard let data = try? Data(contentsOf: url) else { return [] }
      return data.split(separator: 0x0A).compactMap { try? decoder.decode(T.self, from: $0) }
    }
  }

  /// An exclusive `flock` on a lock file, tried for at most 100 ms.
  private struct Lock {
    let fd: Int32

    init?(_ url: URL) {
      fd = open(url.path(percentEncoded: false), O_WRONLY | O_CREAT | O_CLOEXEC, 0o600)
      guard fd >= 0 else { return nil }
      let deadline = ContinuousClock.now + .milliseconds(100)
      while flock(fd, LOCK_EX | LOCK_NB) != 0 {
        guard ContinuousClock.now < deadline else {
          close(fd)
          return nil
        }
        usleep(2_000)
      }
    }

    func release() {
      flock(fd, LOCK_UN)
      close(fd)
    }
  }
}

/// A named count that is cheap to bump from anywhere, a view's `body` in a
/// release build included: how often something ran.
public final class Counter: Sendable {
  public let name: String
  private let count = OSAllocatedUnfairLock(initialState: UInt64(0))

  public init(_ name: String) { self.name = name }

  public func increment(by amount: UInt64 = 1) {
    count.withLock { $0 &+= amount }
  }

  public var value: UInt64 { count.withLock { $0 } }
}
