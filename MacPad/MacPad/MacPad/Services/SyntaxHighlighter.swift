import AppKit
import SwiftUI

/// A compiled syntax rule: a regular expression plus the color its matches get.
struct SyntaxHighlightRule {
  let regex: NSRegularExpression
  let color: NSColor
}

/// Range-limited syntax highlighting engine.
///
/// The engine only ever paints the `.foregroundColor` attribute inside the
/// requested range. It never changes characters, fonts, paragraph styles,
/// selection or typing attributes, and the ranges it computes can be inspected
/// without an `NSTextView` (which keeps it easy to unit test).
enum SyntaxHighlighter {
  /// Safety cap on the context window (in UTF-16 units) used for a single
  /// incremental highlight pass. Keeps per-keystroke work bounded on huge files.
  static let maxContextWindow = 8_000

  /// Compile pattern/color pairs into rules. Invalid patterns are skipped.
  static func compile(_ patterns: [(pattern: String, color: NSColor)]) -> [SyntaxHighlightRule] {
    var rules: [SyntaxHighlightRule] = []
    rules.reserveCapacity(patterns.count)
    for (pattern, color) in patterns {
      guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { continue }
      rules.append(SyntaxHighlightRule(regex: regex, color: color))
    }
    return rules
  }

  /// Expand `range` to whole lines and by a bounded amount of surrounding
  /// context so multi-line constructs (block comments, doc comments) keep their
  /// opening delimiters while work stays proportional to the edited region.
  static func expandedRange(
    for range: NSRange, in string: NSString, lookback: Int = 2_000, lookahead: Int = 500
  ) -> NSRange {
    let length = string.length
    guard length > 0 else { return NSRange(location: 0, length: 0) }
    let clamped = NSIntersectionRange(range, NSRange(location: 0, length: length))
    guard clamped.length > 0 else { return NSRange(location: 0, length: 0) }

    let start = max(0, clamped.location - min(lookback, maxContextWindow))
    let end = min(length, NSMaxRange(clamped) + min(lookahead, maxContextWindow))

    let lineStart = string.lineRange(for: NSRange(location: start, length: 0)).location
    let probe = end > 0 ? end - 1 : 0
    let lineEnd = min(length, NSMaxRange(string.lineRange(for: NSRange(location: probe, length: 0))))
    let finalEnd = max(end, lineEnd)
    return NSRange(location: lineStart, length: finalEnd - lineStart)
  }

  /// Compute non-overlapping colored spans inside `range`.
  ///
  /// Rules are applied in order and later rules win over earlier ones (the same
  /// precedence the original highlighter used). Matching only happens inside
  /// `range`, so callers decide how much context to give.
  static func spans(
    in string: NSString, range: NSRange, rules: [SyntaxHighlightRule]
  ) -> [(range: NSRange, color: NSColor)] {
    let clamped = NSIntersectionRange(range, NSRange(location: 0, length: string.length))
    guard clamped.length > 0, !rules.isEmpty else { return [] }

    let count = clamped.length
    var slots = [NSColor?](repeating: nil, count: count)
    let source = string as String

    for rule in rules {
      rule.regex.enumerateMatches(in: source, options: [], range: clamped) { match, _, _ in
        guard let match = match else { return }
        let matchRange = match.range
        guard matchRange.location != NSNotFound, matchRange.length > 0 else { return }
        let localStart = max(matchRange.location, clamped.location) - clamped.location
        let localEnd =
          min(matchRange.location + matchRange.length, clamped.location + clamped.length)
          - clamped.location
        guard localStart < localEnd else { return }
        for index in localStart..<localEnd {
          slots[index] = rule.color
        }
      }
    }

    var result: [(range: NSRange, color: NSColor)] = []
    var runStart: Int?
    var runColor: NSColor?

    for index in 0..<count {
      let color = slots[index]
      if let start = runStart, let current = runColor, let color, colorsEqual(color, current) {
        continue
      }
      if let start = runStart, let current = runColor {
        result.append((NSRange(location: clamped.location + start, length: index - start), current))
      }
      runStart = color == nil ? nil : index
      runColor = color
    }
    if let start = runStart, let current = runColor {
      result.append((NSRange(location: clamped.location + start, length: count - start), current))
    }
    return result
  }

  /// Apply `baseColor` to `range` and overlay the syntax colors for that range.
  /// Only `.foregroundColor` is modified, and only inside `range`.
  static func apply(
    to storage: NSTextStorage, range: NSRange, rules: [SyntaxHighlightRule], baseColor: NSColor
  ) {
    let length = storage.length
    guard length > 0 else { return }
    let target = NSIntersectionRange(range, NSRange(location: 0, length: length))
    guard target.length > 0 else { return }

    let string = storage.string as NSString
    let context = expandedRange(for: target, in: string)
    let colored = spans(in: string, range: context, rules: rules)

    storage.beginEditing()
    storage.addAttribute(.foregroundColor, value: baseColor, range: target)
    for span in colored {
      let clipped = NSIntersectionRange(span.range, target)
      if clipped.length > 0 {
        storage.addAttribute(.foregroundColor, value: span.color, range: clipped)
      }
    }
    storage.endEditing()
  }

  static func colorsEqual(_ a: NSColor, _ b: NSColor) -> Bool {
    guard let ra = a.usingColorSpace(.sRGB), let rb = b.usingColorSpace(.sRGB) else {
      return a.isEqual(b)
    }
    return abs(ra.redComponent - rb.redComponent) < 0.001
      && abs(ra.greenComponent - rb.greenComponent) < 0.001
      && abs(ra.blueComponent - rb.blueComponent) < 0.001
      && abs(ra.alphaComponent - rb.alphaComponent) < 0.001
  }
}
