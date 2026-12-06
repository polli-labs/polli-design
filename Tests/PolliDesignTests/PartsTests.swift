import Foundation
import SwiftUI
import Testing

@testable import PolliDesign

@available(macOS 26, *)
@Test func insertionIsInkOnTheAccentWash() {
  let text = MarkedText.attributed([Run(s: "Keep"), Run(m: "ins", s: "these words"), Run(s: ".")])
  #expect(String(text.characters) == "Keep these words.")
  let inserted = text.runs.filter { $0.backgroundColor == MarkedText.insertWash }
  #expect(inserted.count == 1)
  #expect(inserted.first.map { String(text[$0.range].characters) } == "these words")
  #expect(inserted.first?.foregroundColor == Palette.ink)
  // Prose inherits the view's scaled font.
  #expect(inserted.first?.font == nil)
}

@available(macOS 26, *)
@Test func deletionIsStruckInSecondaryInk() {
  let text = MarkedText.attributed([Run(s: "Keep"), Run(m: "del", s: "old words")])
  #expect(String(text.characters) == "Keep old words")
  let deleted = text.runs.filter { $0.strikethroughStyle == .single }
  #expect(deleted.count == 1)
  #expect(deleted.first.map { String(text[$0.range].characters) } == "old words")
  #expect(deleted.first?.foregroundColor == Palette.inkSecondary)
}

@available(macOS 26, *)
@Test func newLinkIsUnderlinedOnTheWash() {
  let text = MarkedText.attributed([Run(m: "ins", s: "the example service", style: "link")])
  #expect(text.runs.first?.underlineStyle == .single)
  #expect(text.runs.first?.foregroundColor == Palette.ink)
  #expect(text.runs.first?.backgroundColor == MarkedText.insertWash)
}

@available(macOS 26, *)
@Test func configLineMarksItsChangedWordInMono() {
  let passage = Passage(
    path: "config.toml", mono: true,
    runs: [
      Run(
        m: "mix", s: "host = beta", style: "code",
        parts: [
          Run(s: "host =", style: "code"), Run(m: "del", s: "alpha", style: "code"),
          Run(m: "ins", s: "beta", style: "code"),
        ])
    ])
  let lines = MarkedText.attributedLines(passage)
  #expect(lines.count == 1)
  let text = lines[0]
  #expect(String(text.characters) == "host = alpha beta")
  #expect(text.runs.allSatisfy { $0.font == Typeface.mono.font })
  #expect(text.runs.filter { $0.strikethroughStyle == .single }.count == 1)
  #expect(text.runs.filter { $0.backgroundColor == MarkedText.insertWash }.count == 1)
}

@available(macOS 26, *)
@Test func codeRunInProseIsMono() {
  let text = MarkedText.attributed([Run(s: "Run"), Run(s: "comb sync", style: "code")])
  #expect(text.runs.contains { $0.font == Typeface.mono.font })
}

@available(macOS 26, *)
@Test func excerptStartsJustBeforeTheFirstChange() {
  let passage = Passage(
    path: "AGENTS.md",
    runs: [
      Run(s: "one two three four five six seven"), Run(m: "ins", s: "new"), Run(s: "tail"),
    ])
  let excerpt = MarkedText.excerpt(passage)
  #expect(excerpt.runs.map(\.s) == ["…three four five six seven", "new", "tail"])
}

@available(macOS 26, *)
@Test func passageKeepsCombsWireFormat() throws {
  let json = #"{"path":"a.md","mono":false,"runs":[{"m":"ins","s":"x","style":"plain"}]}"#
  let passage = try JSONDecoder().decode(Passage.self, from: Data(json.utf8))
  #expect(passage == Passage(path: "a.md", runs: [Run(m: "ins", s: "x")]))
}

@available(macOS 26, *)
@Test func matrixQuantitySteps() {
  #expect(
    [-1, 0, 1, 2, 3, 4, 7, 8, 100].map { DotMatrix.level($0) } == [0, 0, 1, 2, 2, 3, 3, 4, 4])
}

@available(macOS 26, *)
@Test func reduceMotionMovesNothing() {
  #expect(Motion.fold(reduced: true) == nil)
  #expect(Motion.fold(reduced: false) != nil)
  #expect(Motion.rolling(reduced: true) == nil)
  #expect(Motion.rippleDelay(9, reduced: true) == 0)
}

@available(macOS 26, *)
@Test func rippleEndsUnderItsLimit() {
  #expect(Motion.rippleDelay(0) == 0)
  #expect(Motion.rippleDelay(3) == 3 * Motion.rippleStagger)
  for index in [0, 10, 100, 10_000] {
    #expect(Motion.rippleDelay(index) + Motion.rippleEach < Motion.rippleLimit + 1e-9)
  }
}

@available(macOS 26, *)
@Test @MainActor func voicesDrawTheGrammar() {
  #expect(Voice.yours.dash.isEmpty && Voice.yours.ruleWidth == 1)
  #expect(Voice.theirs.dash == [2, 2] && Voice.theirs.ruleWidth == 1)
  #expect(Voice.open.ruleWidth == 3)
  #expect(Voice.allCases.map(\.glyph) == ["│", "╎", "≈"])
  let person = Ring(.yours)
  #expect(person.filled && person.color == Voice.yours.rule)
  let agent = Ring(.theirs)
  #expect(!agent.filled && agent.color == Voice.theirs.text)
}

@available(macOS 26, *)
@Test func typefaceVariantsKeepTheirSize() {
  #expect(Typeface.caption.weight(.regular).desk == 11)
  #expect(Typeface.caption.weight(.regular).deskWeight == .regular)
  #expect(Typeface.rowTitle.pocketWeight == .medium)
  #expect(Typeface.body.reading.desk == 13)
}

@available(macOS 26, *)
@Test func ageIsRelativeOnlyUnderADay() {
  let now = Date(timeIntervalSince1970: 1_764_950_000)
  let locale = Locale(identifier: "en_US")
  #expect(Age.text(since: now.addingTimeInterval(-240), now: now, locale: locale) == "4 min. ago")
  #expect(Age.text(since: now, now: now, locale: locale) == "now")
  // A clock that runs ahead never reads as the future.
  #expect(Age.text(since: now.addingTimeInterval(30), now: now, locale: locale) == "now")
  let old = Age.text(since: now.addingTimeInterval(-3 * 86_400), now: now, locale: locale)
  #expect(!old.contains("ago") && old.contains("Dec"))
}

@available(macOS 26, *)
@Test func slowHostLineNamesAgeAndWhatIsStillBeingRead() {
  let now = Date(timeIntervalSince1970: 1_764_950_000)
  let line = SlowHostState<EmptyView>.line(
    lastRead: now.addingTimeInterval(-240), reading: "worm's sessions", now: now)
  #expect(line.hasPrefix("Read "))
  #expect(line.hasSuffix(" · Still reading worm's sessions"))
}
