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

/// Names say what the value is in full words: `buffer`, `index`, `context`, never `buf`, `idx`,
/// `ctx`.
///
/// A declared name is split into words at changes of case, digits and underscores, and each word is
/// looked up in `flowkeyStyle.abbreviations`; a single-letter entry such as `n` matches only a whole
/// name. Names in `flowkeyStyle.allowedNames` are accepted, as is the
/// single loop index `i` and domain letters such as `x`, `y` and `t`, which the default list leaves
/// out.
///
/// Lint: A declared name holding an abbreviation yields a lint error.
@_spi(Rules)
public final class NoAbbreviatedNames: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
    guard token.isDeclaredName else {
      return .visitChildren
    }
    let style = context.configuration.flowkeyStyle
    let name = token.text.trimmingCharacters(in: ["`"])
    if style.allowedNames.contains(name) {
      return .visitChildren
    }
    // A single-letter abbreviation is only the whole name, so that `i18n` or `xValue` pass.
    for word in name.identifierWords where word.count > 1 || word == name {
      if let fullWord = style.abbreviations[word] {
        diagnose(.nameInFullWords(name: name, abbreviation: word, fullWord: fullWord), on: token)
        break
      }
    }
    return .visitChildren
  }
}

extension Finding.Message {
  fileprivate static func nameInFullWords(name: String, abbreviation: String, fullWord: String) -> Finding.Message {
    "'\(name)' abbreviates '\(abbreviation)'; name it in full words, such as '\(fullWord)' (swift-style: Names)"
  }
}
