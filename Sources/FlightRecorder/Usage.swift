// What a process has spent: CPU time, memory footprint and physical disk
// bytes, read from the kernel without privileges. A value that can't be read
// is absent, never zero.

import Foundation

#if os(macOS)
  import Darwin
#endif

public struct ProcessUsage: Hashable, Sendable {
  public var userMs: UInt64
  public var systemMs: UInt64
  /// The current physical footprint in KiB. macOS exposes no peak here.
  public var footprintKB: UInt64
  /// Bytes the process wrote to disk, after the cache.
  public var bytesWritten: UInt64
  /// Bytes the process read from disk, after the cache.
  public var bytesRead: UInt64

  public init(
    userMs: UInt64, systemMs: UInt64, footprintKB: UInt64, bytesWritten: UInt64,
    bytesRead: UInt64
  ) {
    self.userMs = userMs
    self.systemMs = systemMs
    self.footprintKB = footprintKB
    self.bytesWritten = bytesWritten
    self.bytesRead = bytesRead
  }

  /// A same-user process's usage on macOS; nil when it has exited, belongs
  /// to someone else, or the platform has no reader (iOS).
  public static func read(pid: Int32 = ProcessInfo.processInfo.processIdentifier)
    -> ProcessUsage?
  {
    #if os(macOS)
      var info = rusage_info_v2()
      let rc = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
          proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
        }
      }
      guard rc == 0 else { return nil }
      return ProcessUsage(
        userMs: milliseconds(ticks: info.ri_user_time),
        systemMs: milliseconds(ticks: info.ri_system_time),
        footprintKB: info.ri_phys_footprint / 1024,
        bytesWritten: info.ri_diskio_byteswritten,
        bytesRead: info.ri_diskio_bytesread)
    #else
      return nil
    #endif
  }

  #if os(macOS)
    /// rusage CPU times are Mach absolute-time ticks, not nanoseconds: on
    /// Apple silicon one tick is 125/3 ns.
    static func milliseconds(ticks: UInt64) -> UInt64 {
      UInt64(Double(ticks) * timebase / 1_000_000)
    }

    private static let timebase: Double = {
      var info = mach_timebase_info()
      guard mach_timebase_info(&info) == KERN_SUCCESS, info.denom > 0 else { return 1 }
      return Double(info.numer) / Double(info.denom)
    }()
  #endif
}
