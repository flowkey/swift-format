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

import SwiftParser
import SwiftSyntax

/// Sets the blank lines of pretty-printed source by flowkey's paragraph rules.
///
/// Whether a statement spans several lines is only known once it is printed, so this runs on the
/// printed text. It changes only the number of newlines between lines, which changes no line's
/// length, so the result is as stable as the printed text it starts from.
enum ParagraphSpacing {
  /// Whether `configuration` asks for any of the spacing this type applies.
  static func isEnabled(in configuration: FlowkeyStyleConfiguration) -> Bool {
    configuration.blankLineAfterMultilineStatements
      || configuration.blankLineBeforeDocumentationComments
      || configuration.switchCaseBlankLines
  }

  /// Returns `source` with the blank lines `configuration` asks for.
  static func apply(to source: String, configuration: FlowkeyStyleConfiguration) -> String {
    let sourceFile = Parser.parse(source: source)
    if shouldFormatterIgnore(file: sourceFile) {
      return source
    }
    let collector = SpacingCollector(
      configuration: configuration,
      converter: SourceLocationConverter(fileName: "", tree: sourceFile)
    )
    collector.walk(sourceFile)
    if collector.newlineChanges.isEmpty {
      return source
    }
    return NewlineRewriter(newlineChanges: collector.newlineChanges).rewrite(sourceFile).description
  }
}

/// A change to the newlines in a token's leading trivia.
private enum NewlineChange {
  /// At least one blank line before the token's first line of content (its first comment, or the
  /// token itself).
  case blankLineBeforeToken

  /// At least one blank line before the first `///` comment in the token's leading trivia.
  case blankLineBeforeDocumentationComment

  /// No blank line before the token, when its leading trivia holds only whitespace.
  case noBlankLine
}

private final class SpacingCollector: SyntaxAnyVisitor {
  let configuration: FlowkeyStyleConfiguration
  let converter: SourceLocationConverter
  var newlineChanges: [SyntaxIdentifier: [NewlineChange]] = [:]

  init(configuration: FlowkeyStyleConfiguration, converter: SourceLocationConverter) {
    self.configuration = configuration
    self.converter = converter
    super.init(viewMode: .sourceAccurate)
  }

  override func visitAny(_ node: Syntax) -> SyntaxVisitorContinueKind {
    if shouldFormatterIgnore(node: node) {
      return .skipChildren
    }
    return .visitChildren
  }

  override func visit(_ node: CodeBlockItemListSyntax) -> SyntaxVisitorContinueKind {
    if shouldFormatterIgnore(node: Syntax(node)) {
      return .skipChildren
    }
    separateMultilineItems(Array(node))
    return .visitChildren
  }

  override func visit(_ node: MemberBlockItemListSyntax) -> SyntaxVisitorContinueKind {
    if shouldFormatterIgnore(node: Syntax(node)) {
      return .skipChildren
    }
    separateMultilineItems(Array(node))
    return .visitChildren
  }

  override func visit(_ node: SwitchExprSyntax) -> SyntaxVisitorContinueKind {
    if shouldFormatterIgnore(node: Syntax(node)) {
      return .skipChildren
    }
    if configuration.switchCaseBlankLines {
      spaceCases(node.cases)
      add(.noBlankLine, before: node.rightBrace)
    }
    return .visitChildren
  }

  override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
    if configuration.blankLineBeforeDocumentationComments,
      token.leadingTrivia.contains(where: \.isDocumentationLineComment),
      !opensBlock(token)
    {
      add(.blankLineBeforeDocumentationComment, before: token)
    }
    return .skipChildren
  }

  private func separateMultilineItems<Item: SyntaxProtocol>(_ items: [Item]) {
    guard configuration.blankLineAfterMultilineStatements else {
      return
    }
    for (item, nextItem) in zip(items, items.dropFirst()) where spansSeveralLines(item) {
      if let nextToken = nextItem.firstToken(viewMode: .sourceAccurate) {
        add(.blankLineBeforeToken, before: nextToken)
      }
    }
  }

  private func spaceCases(_ cases: SwitchCaseListSyntax) {
    let caseList = Array(cases)
    for (switchCase, nextCase) in zip(caseList, caseList.dropFirst()) {
      guard let nextToken = nextCase.firstToken(viewMode: .sourceAccurate) else {
        continue
      }
      if spansSeveralLines(switchCase) || spansSeveralLines(nextCase) {
        add(.blankLineBeforeToken, before: nextToken)
      } else {
        add(.noBlankLine, before: nextToken)
      }
    }
  }

  /// Whether the node's text, without its leading and trailing trivia, spans several lines.
  private func spansSeveralLines<Node: SyntaxProtocol>(_ node: Node) -> Bool {
    let startLine = node.startLocation(converter: converter, afterLeadingTrivia: true).line
    let endLine = node.endLocation(converter: converter, afterTrailingTrivia: false).line
    return startLine != endLine
  }

  /// Whether `token` is the first thing in its block: it follows an opening brace, a conditional
  /// compilation directive, or nothing.
  private func opensBlock(_ token: TokenSyntax) -> Bool {
    guard let previousToken = token.previousToken(viewMode: .sourceAccurate) else {
      return true
    }
    if previousToken.tokenKind == .leftBrace || previousToken.tokenKind == .poundElse {
      return true
    }
    var ancestor = previousToken.parent
    while let node = ancestor {
      if let clause = node.as(IfConfigClauseSyntax.self), let condition = clause.condition {
        return condition.lastToken(viewMode: .sourceAccurate) == previousToken
      }
      ancestor = node.parent
    }
    return false
  }

  private func add(_ change: NewlineChange, before token: TokenSyntax) {
    newlineChanges[token.id, default: []].append(change)
  }
}

private final class NewlineRewriter: SyntaxRewriter {
  let newlineChanges: [SyntaxIdentifier: [NewlineChange]]

  init(newlineChanges: [SyntaxIdentifier: [NewlineChange]]) {
    self.newlineChanges = newlineChanges
    super.init(viewMode: .sourceAccurate)
  }

  override func visit(_ token: TokenSyntax) -> TokenSyntax {
    guard let changes = newlineChanges[token.id] else {
      return token
    }
    var pieces = Array(token.leadingTrivia)
    for change in changes {
      switch change {
      case .blankLineBeforeToken:
        if let index = pieces.firstIndex(where: { !$0.isSpaceOrTab }) {
          ensureBlankLine(in: &pieces, at: index)
        }

      case .blankLineBeforeDocumentationComment:
        if let commentIndex = pieces.firstIndex(where: \.isDocumentationLineComment),
          let newlinesIndex = pieces[..<commentIndex].lastIndex(where: { !$0.isSpaceOrTab })
        {
          ensureBlankLine(in: &pieces, at: newlinesIndex)
        }

      case .noBlankLine:
        if pieces.allSatisfy({ $0.isSpaceOrTab || $0.isNewlines }),
          let index = pieces.firstIndex(where: \.isNewlines)
        {
          pieces[index] = .newlines(1)
        }
      }
    }
    return token.with(\.leadingTrivia, Trivia(pieces: pieces))
  }

  /// Turns the newlines at `index` into at least two, if the piece there is newlines.
  private func ensureBlankLine(in pieces: inout [TriviaPiece], at index: Int) {
    if case .newlines(let count) = pieces[index], count < 2 {
      pieces[index] = .newlines(2)
    }
  }
}

extension TriviaPiece {
  fileprivate var isSpaceOrTab: Bool {
    switch self {
    case .spaces, .tabs: return true
    default: return false
    }
  }

  fileprivate var isNewlines: Bool {
    if case .newlines = self {
      return true
    }
    return false
  }

  fileprivate var isDocumentationLineComment: Bool {
    if case .docLineComment = self {
      return true
    }
    return false
  }
}
