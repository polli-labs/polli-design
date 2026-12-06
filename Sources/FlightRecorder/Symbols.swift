// Release symbols: the `symbols.json` comb and polytop publish with each
// release, and the identity of the binaries loaded in this process, so a
// report's UUID resolves to the asset that symbolicates it.

import Foundation

#if canImport(MachO)
  import MachO
#endif

/// One binary's symbol asset in a release.
public struct SymbolRecord: Codable, Hashable, Sendable {
  public var binary: String
  /// The target triple, e.g. `aarch64-apple-darwin`.
  public var target: String
  /// A Mach-O UUID (uppercase, hyphenated) or a GNU build ID (lowercase hex).
  public var identity: String
  /// The release asset's file name: `<binary>-<target>.dSYM.zip` or `.debug.zst`.
  public var asset: String

  public init(binary: String, target: String, identity: String, asset: String) {
    self.binary = binary
    self.target = target
    self.identity = identity
    self.asset = asset
  }

  enum CodingKeys: String, CodingKey {
    case binary, target, asset
    case identity = "uuid_or_build_id"
  }
}

/// A release's `symbols.json`: an array of records.
public struct SymbolManifest: Hashable, Sendable {
  public enum Invalid: Error, Equatable {
    /// A record has no identity.
    case noIdentity(binary: String)
    /// An asset is not a bare file name.
    case assetPath(String)
    /// Two records claim one identity.
    case duplicate(String)
  }

  public var records: [SymbolRecord]

  /// Checks what the release jobs promise: every record has an identity, each
  /// identity appears once, and every asset is a bare file name.
  public init(records: [SymbolRecord]) throws {
    var seen = Set<String>()
    for record in records {
      let key = Self.normalized(record.identity)
      guard !key.isEmpty else { throw Invalid.noIdentity(binary: record.binary) }
      guard seen.insert(key).inserted else { throw Invalid.duplicate(record.identity) }
      let name = record.asset
      guard !name.isEmpty, !name.contains("/"), name != ".", name != ".." else {
        throw Invalid.assetPath(name)
      }
    }
    self.records = records
  }

  public init(json: Data) throws {
    try self.init(records: JSONDecoder().decode([SymbolRecord].self, from: json))
  }

  /// The record for an identity however a report writes it: any case, with
  /// or without hyphens or angle brackets.
  public func record(for identity: String) -> SymbolRecord? {
    let key = Self.normalized(identity)
    return records.first { Self.normalized($0.identity) == key }
  }

  static func normalized(_ identity: String) -> String {
    identity.lowercased().filter(\.isHexDigit)
  }
}

#if canImport(MachO)
  /// A Mach-O image loaded in this process.
  public struct BinaryImage: Hashable, Sendable {
    public var path: String
    /// Uppercase and hyphenated, as `dwarfdump --uuid` and `symbols.json` write it.
    public var uuid: String
    /// Where the image's header is mapped: the load address `atos -l` takes.
    public var loadAddress: UInt

    /// The main executable.
    public static var main: BinaryImage? { image(at: 0) }

    /// Every loaded image that has a UUID.
    public static func loaded() -> [BinaryImage] {
      (0..<_dyld_image_count()).compactMap(image(at:))
    }

    static func image(at index: UInt32) -> BinaryImage? {
      guard let header = _dyld_get_image_header(index), let name = _dyld_get_image_name(index),
        let uuid = uuid(of: header)
      else { return nil }
      return BinaryImage(
        path: String(cString: name), uuid: uuid.uuidString, loadAddress: UInt(bitPattern: header))
    }

    /// The `LC_UUID` load command of a 64-bit image.
    static func uuid(of header: UnsafePointer<mach_header>) -> UUID? {
      guard header.pointee.magic == MH_MAGIC_64 else { return nil }
      var cursor = UnsafeRawPointer(header).advanced(by: MemoryLayout<mach_header_64>.size)
      for _ in 0..<header.pointee.ncmds {
        let command = cursor.loadUnaligned(as: load_command.self)
        if command.cmd == UInt32(LC_UUID) {
          return UUID(uuid: cursor.loadUnaligned(as: uuid_command.self).uuid)
        }
        guard command.cmdsize > 0 else { return nil }
        cursor = cursor.advanced(by: Int(command.cmdsize))
      }
      return nil
    }
  }
#endif
