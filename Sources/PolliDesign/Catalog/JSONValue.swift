// The JSON an agent sends, kept as data: a document's components and its data
// model are values of this type, read and written by JSON Pointer.

import Foundation

/// A JSON value.
@available(macOS 26, *)
public enum JSONValue: Hashable, Sendable {
  case null
  case bool(Bool)
  case number(Double)
  case string(String)
  case array([JSONValue])
  case object([String: JSONValue])

  public var string: String? {
    if case .string(let value) = self { return value }
    return nil
  }

  public var object: [String: JSONValue]? {
    if case .object(let value) = self { return value }
    return nil
  }

  public var array: [JSONValue]? {
    if case .array(let value) = self { return value }
    return nil
  }

  /// False for null, false, "", [] and {}; what an action's `requires` tests.
  public var isPresent: Bool {
    switch self {
    case .null: false
    case .bool(let value): value
    case .number: true
    case .string(let value): !value.isEmpty
    case .array(let value): !value.isEmpty
    case .object(let value): !value.isEmpty
    }
  }

  /// The value at an RFC 6901 pointer such as `/rules/0`; nil when nothing
  /// is there. The pointer "" is the whole value.
  public func value(at pointer: String) -> JSONValue? {
    guard let tokens = Self.tokens(pointer) else { return nil }
    var here = self
    for token in tokens {
      switch here {
      case .object(let object):
        guard let next = object[token] else { return nil }
        here = next
      case .array(let array):
        guard let index = Int(token), array.indices.contains(index) else { return nil }
        here = array[index]
      default:
        return nil
      }
    }
    return here
  }

  /// Sets the value at `pointer`, making objects on the way where nothing
  /// is. Returns false, and changes nothing, when the pointer is malformed or
  /// runs through a value that is neither an object nor an array.
  @discardableResult
  public mutating func set(_ value: JSONValue, at pointer: String) -> Bool {
    guard let tokens = Self.tokens(pointer) else { return false }
    guard let next = Self.setting(value, in: self, at: tokens[...]) else { return false }
    self = next
    return true
  }

  private static func setting(
    _ value: JSONValue, in here: JSONValue, at tokens: ArraySlice<String>
  ) -> JSONValue? {
    guard let token = tokens.first else { return value }
    switch here {
    case .object(var object):
      guard let child = setting(value, in: object[token] ?? .object([:]), at: tokens.dropFirst())
      else { return nil }
      object[token] = child
      return .object(object)
    case .array(var array):
      guard let index = Int(token), array.indices.contains(index),
        let child = setting(value, in: array[index], at: tokens.dropFirst())
      else { return nil }
      array[index] = child
      return .array(array)
    case .null:
      return setting(value, in: .object([:]), at: tokens)
    default:
      return nil
    }
  }

  /// A pointer's reference tokens, unescaped; nil unless it is "" or starts
  /// with "/".
  static func tokens(_ pointer: String) -> [String]? {
    if pointer.isEmpty { return [] }
    guard pointer.hasPrefix("/") else { return nil }
    return pointer.dropFirst().split(separator: "/", omittingEmptySubsequences: false).map {
      $0.replacingOccurrences(of: "~1", with: "/").replacingOccurrences(of: "~0", with: "~")
    }
  }
}

@available(macOS 26, *)
extension JSONValue: Codable {
  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    if container.decodeNil() {
      self = .null
    } else if let value = try? container.decode(Bool.self) {
      self = .bool(value)
    } else if let value = try? container.decode(Double.self) {
      self = .number(value)
    } else if let value = try? container.decode(String.self) {
      self = .string(value)
    } else if let value = try? container.decode([JSONValue].self) {
      self = .array(value)
    } else {
      self = .object(try container.decode([String: JSONValue].self))
    }
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    switch self {
    case .null: try container.encodeNil()
    case .bool(let value): try container.encode(value)
    case .number(let value):
      // Whole numbers go out as integers: `1`, not `1.0`.
      if value.rounded() == value, abs(value) < 1e15 {
        try container.encode(Int64(value))
      } else {
        try container.encode(value)
      }
    case .string(let value): try container.encode(value)
    case .array(let value): try container.encode(value)
    case .object(let value): try container.encode(value)
    }
  }
}
