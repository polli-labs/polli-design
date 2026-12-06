// A change shown as the text itself.

import SwiftUI

/// A run of a passage: `m` is `same`, `ins`, `del`, or `mix` (a config line
/// whose changed words are in `parts`); `style` is `plain`, `link` or `code`.
/// The Codable format is Comb's; its field names are its wire names.
@available(macOS 26, *)
public struct Run: Codable, Hashable, Sendable {
  public var m: String
  public var s: String
  public var style: String
  public var parts: [Run]?

  public init(m: String = "same", s: String, style: String = "plain", parts: [Run]? = nil) {
    self.m = m
    self.s = s
    self.style = style
    self.parts = parts
  }
}

/// A marked passage: prose runs, or (`mono`) one run per config line.
@available(macOS 26, *)
public struct Passage: Codable, Hashable, Sendable {
  public var path: String
  public var mono: Bool
  public var runs: [Run]

  public init(path: String, mono: Bool = false, runs: [Run]) {
    self.path = path
    self.mono = mono
    self.runs = runs
  }
}

/// The paragraph as it now stands: an insertion on an accent wash (it shows
/// what the primary action will do), a deletion struck through in secondary
/// ink. Config is marked a line at a time in mono, its changed words inside.
@available(macOS 26, *)
public struct MarkedText: View {
  var passage: Passage
  var small: Bool

  public init(_ passage: Passage, small: Bool = false) {
    self.passage = passage
    self.small = small
  }

  /// The wash behind inserted text.
  nonisolated public static let insertWash = Palette.accent.opacity(0.16)
  /// Prose is set to be read.
  nonisolated public static let prose = Typeface.body.reading

  public var body: some View {
    if passage.mono {
      VStack(alignment: .leading, spacing: 2) {
        ForEach(Array(Self.attributedLines(passage).enumerated()), id: \.offset) { _, line in
          Text(line)
            .lineLimit(small ? 1 : 4)
            .truncationMode(.tail)
        }
      }
    } else {
      // Prose runs inherit the scaled font; only code runs set their own.
      Text(Self.attributed(passage.runs))
        .lineLimit(small ? 2 : nil)
        .typeface(Self.prose)
    }
  }

  nonisolated public static func attributedLines(_ passage: Passage) -> [AttributedString] {
    let code = Typeface.mono.font
    if passage.mono {
      return passage.runs.map { run in
        run.parts.map { attributed($0, base: code) } ?? mark(run.s, run, base: code)
      }
    }
    return [attributed(passage.runs, base: prose.font)]
  }

  /// Prose runs take `base`, or the view's font when it is nil; code runs
  /// are always mono.
  nonisolated public static func attributed(_ runs: [Run], base: Font? = nil) -> AttributedString {
    let code = Typeface.mono.font
    var out = AttributedString()
    for (i, run) in runs.enumerated() {
      let glue = i == 0 || run.s.first.map { ",.;:!?)".contains($0) } == true ? "" : " "
      var space = AttributedString(glue)
      space.font = base
      out += space
      out += mark(run.s, run, base: run.style == "code" ? code : base)
    }
    return out
  }

  nonisolated public static func mark(_ text: String, _ run: Run, base: Font?) -> AttributedString {
    var a = AttributedString(text)
    a.font = base
    switch run.m {
    case "ins":
      a.backgroundColor = insertWash
      a.foregroundColor = Palette.ink
    case "del":
      a.strikethroughStyle = .single
      a.foregroundColor = Palette.inkSecondary
    default:
      a.foregroundColor = Palette.ink
    }
    if run.style == "link" {
      a.underlineStyle = .single
    }
    return a
  }

  /// The first change with a little of what surrounds it, for a row that has
  /// two lines to show it in.
  nonisolated public static func excerpt(_ passage: Passage) -> Passage {
    guard !passage.mono, let i = passage.runs.firstIndex(where: { $0.m != "same" }) else {
      // Config: the changed lines, each starting at its first changed word.
      var p = passage
      p.runs = passage.runs.filter { $0.m != "same" }.map { line in
        guard var parts = line.parts, let j = parts.firstIndex(where: { $0.m != "same" }), j > 0
        else { return line }
        let lead = parts[j - 1].s.split(separator: " ").suffix(2).joined(separator: " ")
        parts = [Run(m: "same", s: "…" + lead, style: "code")] + parts[j...]
        var l = line
        l.parts = parts
        return l
      }
      return p
    }
    var runs = Array(passage.runs[i...])
    if i > 0 {
      var lead = passage.runs[i - 1]
      lead.s = "…" + lead.s.split(separator: " ").suffix(5).joined(separator: " ")
      runs.insert(lead, at: 0)
    }
    return Passage(path: passage.path, mono: false, runs: runs)
  }
}
