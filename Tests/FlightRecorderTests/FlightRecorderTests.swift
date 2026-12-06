import Foundation
import Testing

@testable import FlightRecorder

private func fixture(_ name: String) throws -> Data {
  let url = try #require(Bundle.module.url(forResource: "Fixtures/\(name)", withExtension: nil))
  return try Data(contentsOf: url)
}

private func scratch() throws -> URL {
  let url = FileManager.default.temporaryDirectory.appending(path: "flight-\(UUID().uuidString)")
  try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
  return url
}

// MARK: Symbols

@Test func readsPolytopsReleaseManifest() throws {
  let manifest = try SymbolManifest(json: fixture("polytop-v0.5.3-symbols.json"))
  #expect(manifest.records.count == 7)
  let app = try #require(manifest.record(for: "e1997f7c220e3acfa5554f889f37c08a"))
  #expect(app.binary == "Polytop" && app.asset == "Polytop-aarch64-apple-darwin.dSYM.zip")
  // A Linux build ID, as `readelf -n` prints it.
  let linux = try #require(manifest.record(for: "3063ECCD1AEBE12348DA355ED73D595D9B489414"))
  #expect(linux.target == "aarch64-unknown-linux-gnu")
  #expect(manifest.record(for: "<E1997F7C-220E-3ACF-A555-4F889F37C08A>")?.binary == "Polytop")
  #expect(manifest.record(for: "00000000-0000-0000-0000-000000000000") == nil)
}

@Test func refusesAManifestThatBreaksTheReleaseContract() {
  let record = { (identity: String, asset: String) in
    SymbolRecord(binary: "comb", target: "aarch64-apple-darwin", identity: identity, asset: asset)
  }
  #expect(throws: SymbolManifest.Invalid.assetPath("../comb.dSYM.zip")) {
    try SymbolManifest(records: [record("AB", "../comb.dSYM.zip")])
  }
  #expect(throws: SymbolManifest.Invalid.noIdentity(binary: "comb")) {
    try SymbolManifest(records: [record("--", "comb.dSYM.zip")])
  }
  #expect(throws: SymbolManifest.Invalid.duplicate("ab")) {
    try SymbolManifest(records: [record("AB", "a.zip"), record("ab", "b.zip")])
  }
}

@Test func encodesTheReleaseFieldNames() throws {
  let record = SymbolRecord(
    binary: "comb", target: "x86_64-unknown-linux-musl", identity: "abc",
    asset: "comb-x86_64-unknown-linux-musl.debug.zst")
  let json =
    try JSONSerialization.jsonObject(with: JSONEncoder().encode(record)) as? [String: String]
  #expect(json?["uuid_or_build_id"] == "abc")
  #expect(json?.keys.sorted() == ["asset", "binary", "target", "uuid_or_build_id"])
}

#if os(macOS)
  @Test func loadedImagesCarryTheUUIDDwarfdumpReads() throws {
    let images = BinaryImage.loaded()
    #expect(!images.isEmpty)
    #expect(BinaryImage.main != nil)
    // The image holding this test's code.
    let mine = try #require(images.first { $0.loadAddress == UInt(bitPattern: #dsohandle) })
    let dwarfdump = Process()
    dwarfdump.executableURL = URL(filePath: "/usr/bin/xcrun")
    dwarfdump.arguments = ["dwarfdump", "--uuid", mine.path]
    let out = Pipe()
    dwarfdump.standardOutput = out
    try dwarfdump.run()
    dwarfdump.waitUntilExit()
    let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    #expect(
      text.contains("UUID: \(mine.uuid) (arm64") || text.contains("UUID: \(mine.uuid) (x86_64"))
  }

  // MARK: Usage

  @Test func cpuTimeIsMillisecondsNotTicks() throws {
    func userMs() -> UInt64 {
      var ru = rusage()
      getrusage(RUSAGE_SELF, &ru)
      return UInt64(ru.ru_utime.tv_sec) * 1000 + UInt64(ru.ru_utime.tv_usec) / 1000
    }
    var x = 0.0
    while userMs() < 300 { for _ in 0..<100_000 { x += sin(x) + 1 } }
    #expect(x > 0)
    let usage = try #require(ProcessUsage.read())
    let expected = userMs()
    // Ticks read as nanoseconds would be about 40 times too low on Apple silicon.
    #expect(usage.userMs >= expected * 9 / 10 && usage.userMs <= expected)
    #expect(usage.footprintKB > 0)
  }

  @Test func anotherUsersOrAGoneProcessIsAbsent() {
    #expect(ProcessUsage.read(pid: Int32.max) == nil)
  }
#endif

// MARK: Receipts

@Test func readsCombsReceiptsAsWritten() throws {
  let lines = try fixture("comb-runs.jsonl").split(separator: 0x0A)
  let receipts = try lines.map { try JSONDecoder().decode(RunReceipt.self, from: $0) }
  #expect(receipts.count == 2)
  #expect(receipts[0].subcmd == "timer.run" && receipts[0].caller == "timer")
  #expect(receipts[0].wallMs == 1834 && receipts[0].lockWaitMs == 3)
  #expect(receipts[0].maxRssKB == 20480 && receipts[0].bytesWritten == 65536)
  #expect(receipts[1].exitCode == 2 && receipts[1].commit == "unknown")
  // Re-encoding keeps every field comb wrote.
  for (line, receipt) in zip(lines, receipts) {
    let original = try JSONSerialization.jsonObject(with: line) as? NSDictionary
    let again =
      try JSONSerialization.jsonObject(with: JSONEncoder().encode(receipt)) as? NSDictionary
    #expect(original == again)
  }
}

@Test func receiptOmitsUsageItCannotRead() throws {
  let receipt = RunReceipt(
    ts: 1, pid: 2, ppid: 1, version: "1.0.0", commit: "59c74d5a1b2c3d4e", subcmd: "sync",
    caller: "something-else", wallMs: 5, usage: nil, exitCode: 0)
  #expect(receipt.commit == "59c74d5a1b2c")
  #expect(receipt.caller == "cli")
  let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(receipt)) as? [String: Any]
  for key in ["user_ms", "sys_ms", "max_rss_kb", "bytes_written", "bytes_read"] {
    #expect(json?[key] == nil, "\(key) should be absent, not zero")
  }
  #expect(
    RunReceipt(
      ts: 1, pid: 2, ppid: 1, version: "1", commit: "not-a-sha", subcmd: "x", caller: "app",
      wallMs: 1, usage: nil, exitCode: 0
    ).commit == "unknown")
}

@Test func runStartMeasuresThisProcess() {
  let start = RunStart()
  let receipt = start.receipt(
    version: "1.0.0", commit: "unknown", subcmd: "launch", caller: "app", exitCode: 0)
  #expect(receipt.wallMs >= 1)
  #expect(receipt.pid == ProcessInfo.processInfo.processIdentifier)
  #if os(macOS)
    #expect(receipt.maxRssKB != nil)
  #endif
}

@Test func logRotatesToOnePreviousFile() throws {
  let dir = try scratch()
  defer { try? FileManager.default.removeItem(at: dir) }
  let log = ReceiptLog(directory: dir, name: "runs.jsonl", limit: 64)
  for i in 0..<10 { #expect(log.append(["n": i])) }
  let names = try FileManager.default.contentsOfDirectory(atPath: dir.path(percentEncoded: false))
  #expect(Set(names) == ["runs.jsonl", "runs.jsonl.1", "runs.lock"])
  for name in ["runs.jsonl", "runs.jsonl.1"] {
    let path = dir.appending(path: name).path(percentEncoded: false)
    let attributes = try FileManager.default.attributesOfItem(atPath: path)
    #expect((attributes[.size] as? Int ?? .max) <= 64)
    #expect((attributes[.posixPermissions] as? Int) == 0o600)
  }
  let kept = log.read([String: Int].self).compactMap { $0["n"] }
  #expect(kept == Array((10 - kept.count)..<10), "oldest first, newest kept")
}

@Test func busyLockDropsTheLineInsteadOfWaiting() throws {
  let dir = try scratch()
  defer { try? FileManager.default.removeItem(at: dir) }
  let fd = open(
    dir.appending(path: "runs.lock").path(percentEncoded: false), O_WRONLY | O_CREAT, 0o600)
  #expect(flock(fd, LOCK_EX) == 0)
  let started = ContinuousClock.now
  #expect(!ReceiptLog(directory: dir).append(["n": 1]))
  #expect(ContinuousClock.now - started < .seconds(1))
  flock(fd, LOCK_UN)
  close(fd)
  #expect(ReceiptLog(directory: dir).append(["n": 1]))
}

@Test func unwritableDirectoryFailsOpen() {
  #expect(!ReceiptLog(directory: URL(filePath: "/dev/null/nope")).append(["n": 1]))
}

@Test func countersAddUpAcrossThreads() async {
  let counter = Counter("body")
  await withTaskGroup(of: Void.self) { group in
    for _ in 0..<8 { group.addTask { for _ in 0..<1000 { counter.increment() } } }
  }
  #expect(counter.value == 8000)
}
