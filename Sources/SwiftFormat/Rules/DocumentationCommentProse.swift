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

/// Documentation comments are written in plain sentences: no label-colon clauses joined by
/// semicolons (`/// The pick as its view: a song group as …; a course …`) and no chains of
/// semicolons.
///
/// A sentence with two or more semicolons, or with a colon followed by a semicolon, is reported.
/// List items (`- …`), code in backticks and code blocks are not inspected. Several parallel items
/// belong in a list.
///
/// Lint: A `///` sentence in either form yields a lint error.
@_spi(Rules)
public final class DocumentationCommentProse: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
    var isInCodeBlock = false
    var paragraph = ""
    var paragraphIndex: Trivia.Index? = nil

    func checkParagraph() {
      if let paragraphIndex, isChained(paragraph) {
        diagnose(.writePlainSentences, on: token, anchor: .leadingTrivia(paragraphIndex))
      }
      paragraph = ""
      paragraphIndex = nil
    }

    for triviaIndex in token.leadingTrivia.indices {
      guard case .docLineComment(let comment) = token.leadingTrivia[triviaIndex] else {
        continue
      }
      let text = comment.dropFirst(3).trimmingCharacters(in: .whitespaces)
      if text.hasPrefix("```") {
        isInCodeBlock.toggle()
        checkParagraph()
        continue
      }
      if isInCodeBlock || text.isEmpty || text.hasPrefix("-") || text.hasPrefix("*") || comment.hasPrefix("///     ") {
        checkParagraph()
        continue
      }
      if paragraphIndex == nil {
        paragraphIndex = triviaIndex
      }
      paragraph += " " + text
    }
    checkParagraph()
    return .visitChildren
  }

  /// Whether a sentence of `paragraph` chains clauses with semicolons, or follows a label and colon
  /// with semicolon-separated clauses. Text in backticks doesn't count.
  private func isChained(_ paragraph: String) -> Bool {
    let prose = paragraph.split(separator: "`", omittingEmptySubsequences: false)
      .enumerated()
      .filter { $0.offset % 2 == 0 }
      .map(\.element)
      .joined(separator: " ")
    for sentence in prose.split(separator: ". ") {
      let semicolonCount = sentence.filter { $0 == ";" }.count
      if semicolonCount >= 2 {
        return true
      }
      if let colon = sentence.firstIndex(of: ":"), sentence[colon...].contains(";") {
        return true
      }
    }
    return false
  }
}

extension Finding.Message {
  fileprivate static let writePlainSentences: Finding.Message =
    "write this doc comment in plain sentences, without label-colon clauses or chains of semicolons; put parallel items in a list (swift-style: Comments)"
}
