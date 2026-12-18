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

extension ExprSyntax {
  /// Whether this is a string built with an operator, such as a GraphQL document written as string
  /// literals joined by `+` over several lines.
  var isStringConcatenation: Bool {
    var leftmost = self
    var isOperation = false
    while true {
      if let infixExpression = leftmost.as(InfixOperatorExprSyntax.self) {
        leftmost = infixExpression.leftOperand
      } else if let sequence = leftmost.as(SequenceExprSyntax.self), let first = sequence.elements.first {
        leftmost = first
      } else {
        break
      }
      isOperation = true
    }
    return isOperation && leftmost.is(StringLiteralExprSyntax.self)
  }
}

extension TokenSyntax {
  /// Whether this identifier is the name a declaration introduces: a type, function, variable,
  /// parameter, enum case or generic parameter.
  var isDeclaredName: Bool {
    guard case .identifier = tokenKind, let parent else {
      return false
    }
    switch parent.as(SyntaxEnum.self) {
    case .identifierPattern, .closureShorthandParameter, .genericParameter, .enumCaseElement:
      return true
    case .functionParameter(let parameter):
      return parameter.secondName == self || (parameter.secondName == nil && parameter.firstName == self)
    case .closureParameter(let parameter):
      return parameter.secondName == self || (parameter.secondName == nil && parameter.firstName == self)
    case .functionDecl, .structDecl, .classDecl, .enumDecl, .protocolDecl, .actorDecl, .typeAliasDecl,
      .associatedTypeDecl, .macroDecl:
      return true
    default:
      return false
    }
  }
}

extension StringProtocol {
  /// The words of an identifier, split at underscores, digits and changes of case, lowercased:
  /// `songIDList` gives `song`, `id`, `list`; `favouriteColour` gives `favourite`, `colour`.
  var identifierWords: [String] {
    let characters = Array(self)
    var words: [String] = []
    var word = ""
    for (characterIndex, character) in characters.enumerated() {
      if !character.isLetter {
        if !word.isEmpty {
          words.append(word)
        }
        word = ""
        continue
      }
      if character.isUppercase && !word.isEmpty {
        let previous = characters[characterIndex - 1]
        let nextIsLowercase = characterIndex + 1 < characters.count && characters[characterIndex + 1].isLowercase
        if previous.isLowercase || (previous.isUppercase && nextIsLowercase) {
          words.append(word)
          word = ""
        }
      }
      word.append(contentsOf: character.lowercased())
    }
    if !word.isEmpty {
      words.append(word)
    }
    return words
  }
}
