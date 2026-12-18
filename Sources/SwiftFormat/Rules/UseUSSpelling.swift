//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2014 - 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//


import SwiftSyntax

/// Names and comments use US spelling: `color`, `behavior`, `center`, never `colour`, `behaviour`,
/// `centre`.
///
/// The names checked are the ones a declaration introduces, so a call into an API spelled otherwise
/// is not reported. The British spellings and their replacements are `flowkeyStyle.britishSpellings`.
///
/// Lint: A declared name or a comment word in British spelling yields a lint error.
@_spi(Rules)
public final class UseUSSpelling: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
    if token.isDeclaredName {
      for word in token.text.identifierWords {
        if let (british, american) = replacement(for: word) {
          diagnose(.useUSSpelling(british: british, american: american), on: token)
        }
      }
    }
    for triviaIndex in token.leadingTrivia.indices {
      checkComment(token.leadingTrivia[triviaIndex], in: token, anchor: .leadingTrivia(triviaIndex))
    }
    for triviaIndex in token.trailingTrivia.indices {
      checkComment(token.trailingTrivia[triviaIndex], in: token, anchor: .trailingTrivia(triviaIndex))
    }
    return .visitChildren
  }

  private func checkComment(_ piece: TriviaPiece, in token: TokenSyntax, anchor: FindingAnchor) {
    switch piece {
    case .lineComment(let text), .docLineComment(let text), .blockComment(let text), .docBlockComment(let text):
      var reported: Set<String> = []
      for word in text.split(whereSeparator: { !$0.isLetter }) {
        if let (british, american) = replacement(for: word.lowercased()), reported.insert(british).inserted {
          diagnose(.useUSSpelling(british: british, american: american), on: token, anchor: anchor)
        }
      }
    default:
      break
    }
  }

  /// The British spelling `word` is built on and its US replacement, if any. A word matches a
  /// spelling as written, with an ending, or, for a spelling ending in `e`, with the `e` dropped
  /// before a verb ending such as `ing` (`centring`, but not `central`, a different word).
  private func replacement(for word: String) -> (british: String, american: String)? {
    let endings = ["", "s", "d", "ed", "ing", "er", "ers", "al", "ally", "ation", "ations", "ite", "ites", "ful", "ly", "less"]
    let endingsAfterDroppedE = ["ed", "ing", "er", "ers", "ation", "ations"]
    for (british, american) in context.configuration.flowkeyStyle.britishSpellings where word.hasPrefix(british.dropLast()) {
      if endings.contains(where: { word == british + $0 }) {
        return (british, american)
      }
      if british.hasSuffix("e") && endingsAfterDroppedE.contains(where: { word == british.dropLast() + $0 }) {
        return (british, american)
      }
    }
    return nil
  }
}

extension Finding.Message {
  fileprivate static func useUSSpelling(british: String, american: String) -> Finding.Message {
    "use US spelling '\(american)' instead of '\(british)' (swift-style: Names)"
  }
}
