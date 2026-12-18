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

/// A `guard` condition is positive: `guard` already means "if not".
///
/// A clause that negates (`!=`, a leading `!`, or `== false`) reads as a double negative; the
/// check is written as an `if` instead. `guard let` and `guard case` clauses are exempt. Closures
/// inside a clause are not inspected.
///
/// Lint: A `guard` with a negated condition clause yields a lint error.
@_spi(Rules)
public final class PositiveGuardConditions: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: GuardStmtSyntax) -> SyntaxVisitorContinueKind {
    for condition in node.conditions {
      guard case .expression(let expression) = condition.condition, isNegated(expression) else {
        continue
      }
      diagnose(.writeIfInstead, on: condition)
    }
    return .visitChildren
  }

  private func isNegated(_ expression: ExprSyntax) -> Bool {
    var tokens = expression.tokens(viewMode: .sourceAccurate).makeIterator()
    var previousToken: TokenSyntax? = nil
    while let token = tokens.next() {
      if token.ancestorOrSelf(mapping: { $0.as(ClosureExprSyntax.self) }) != nil {
        continue
      }
      switch token.tokenKind {
      case .binaryOperator("!="), .prefixOperator("!"):
        return true
      case .keyword(.false):
        if previousToken?.tokenKind == .binaryOperator("==") {
          return true
        }
      default:
        break
      }
      previousToken = token
    }
    return false
  }
}

extension Finding.Message {
  fileprivate static let writeIfInstead: Finding.Message =
    "guard conditions are positive; write this check as an 'if' (swift-style: Conditions)"
}
