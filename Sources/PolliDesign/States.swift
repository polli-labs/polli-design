// The shared states, so every screen gets them and none invents its own.
// Each is in place and at the size of what it stands for; none is a modal,
// a spinner, a banner, a raw error string or a command name.

import SwiftUI

/// What an absence means, in one line where the content would be:
/// "Nothing is waiting for you." No illustration, no icon, no "Get started".
@available(macOS 26, *)
public struct EmptyState: View {
  var line: String
  var minHeight: CGFloat?

  /// `minHeight` keeps the size of the content this replaces.
  public init(_ line: String, minHeight: CGFloat? = nil) {
    self.line = line
    self.minHeight = minHeight
  }

  public var body: some View {
    Text(line)
      .typeface(.body)
      .foregroundStyle(Palette.inkSecondary)
      .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
  }
}

/// The settled size, drawn before it has anything in it: the row shapes of a
/// list or the empty lattice of a matrix. Nothing moves.
@available(macOS 26, *)
public struct LoadingState: View {
  public enum Shape: Sendable, Hashable {
    /// `count` rows of `height`.
    case rows(count: Int, height: CGFloat)
    /// A `DotMatrix` of this size with nothing lit.
    case lattice(columns: Int, lanes: Int)
  }

  var shape: Shape
  var label: String

  public init(_ shape: Shape, label: String = "Loading") {
    self.shape = shape
    self.label = label
  }

  public var body: some View {
    Group {
      switch shape {
      case .rows(let count, let height):
        VStack(spacing: Space.xxs) {
          ForEach(0..<max(count, 0), id: \.self) { _ in
            RoundedRectangle(cornerRadius: Radius.m, style: .continuous)
              .fill(Palette.fill.opacity(0.6))
              .frame(height: max(height - Space.xxs, 0))
          }
        }
        .frame(maxWidth: .infinity, alignment: .top)
      case .lattice(let columns, let lanes):
        DotMatrix(
          columns: columns, now: Double(columns - 1),
          lanes: Array(repeating: .init(counts: [], color: Palette.ink), count: max(lanes, 0)),
          accessibilitySummary: label, scrub: .constant(nil))
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(label)
  }
}

/// A line where the thing would have been: what failed in the person's
/// terms, and the one thing that fixes it ("carbon hasn't synced since
/// 4:10 pm" · Sync Now).
@available(macOS 26, *)
public struct ErrorState: View {
  var line: String
  var action: String
  var perform: () -> Void

  public init(_ line: String, action: String, perform: @escaping () -> Void) {
    self.line = line
    self.action = action
    self.perform = perform
  }

  public var body: some View {
    HStack(spacing: Space.s) {
      Text(line)
        .typeface(.body)
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
      Button(action, action: perform).buttonStyle(.action)
    }
  }
}

/// The gap, drawn and named once: a hollow ring and one line ("worm didn't
/// report after 3:10 pm"). Show it once per view, not per row.
@available(macOS 26, *)
public struct PartialState: View {
  var line: String

  public init(_ line: String) { self.line = line }

  public var body: some View {
    HStack(spacing: Space.xs) {
      Ring(color: Palette.inkTertiary, size: 7)
      Text(line)
        .typeface(.meta)
        .foregroundStyle(Palette.inkSecondary)
    }
    .accessibilityElement(children: .combine)
  }
}

/// Offline or not set up: a state of the whole window with one action, not a
/// stack of per-row warnings.
@available(macOS 26, *)
public struct OfflineState: View {
  var line: String
  var action: String
  var perform: () -> Void

  public init(_ line: String, action: String, perform: @escaping () -> Void) {
    self.line = line
    self.action = action
    self.perform = perform
  }

  public var body: some View {
    VStack(spacing: Space.s) {
      Text(line)
        .typeface(.body)
        .foregroundStyle(Palette.ink)
        .multilineTextAlignment(.center)
      Button(action, action: perform).buttonStyle(.primaryAction)
    }
    .padding(Space.l)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Palette.ground)
  }
}

/// A host that answers slowly. What is known stays drawn from the last good
/// read; one line gives its age and names what is still being read; one
/// action reads again. `reading` is in the person's terms ("worm's
/// sessions"), never a command.
@available(macOS 26, *)
public struct SlowHostState<Content: View>: View {
  var lastRead: Date
  var reading: String
  var retry: () -> Void
  var content: Content

  public init(
    lastRead: Date, reading: String, retry: @escaping () -> Void,
    @ViewBuilder content: () -> Content
  ) {
    self.lastRead = lastRead
    self.reading = reading
    self.retry = retry
    self.content = content()
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: Space.xs) {
      TimelineView(.periodic(from: .now, by: 30)) { context in
        HStack(spacing: Space.xs) {
          Text(Self.line(lastRead: lastRead, reading: reading, now: context.date))
            .typeface(.meta)
            .foregroundStyle(Palette.inkSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
          Button("Retry", action: retry).buttonStyle(.action)
        }
      }
      content
    }
  }

  /// "Read 4 min ago · Still reading worm's sessions"
  nonisolated public static func line(lastRead: Date, reading: String, now: Date = .now) -> String {
    "Read \(Age.text(since: lastRead, now: now)) · Still reading \(reading)"
  }
}

/// How long ago, the way the Mac writes it: relative under a day
/// ("4 min ago"), the date and time after.
@available(macOS 26, *)
public enum Age {
  public static func text(
    since date: Date, now: Date = .now, locale: Locale = .autoupdatingCurrent
  ) -> String {
    let elapsed = now.timeIntervalSince(date)
    guard elapsed < 86_400 else {
      return date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(locale))
    }
    let formatter = RelativeDateTimeFormatter()
    formatter.locale = locale
    formatter.unitsStyle = .short
    formatter.dateTimeStyle = .named
    return formatter.localizedString(for: min(date, now), relativeTo: now)
  }
}
