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

/// An optional is not turned into a condition with `?? true` or `?? false`.
///
/// The reader has to work out what nil means. The optional is unwrapped and each case stated
/// (`guard let secret else { … }`), or, when the condition is one fact, compared
/// (`purchase?.isRenewal == true`).
///
/// Lint: A `??` whose right operand is the literal `true` or `false` yields a lint error.
@_spi(Rules)
public final class NoBooleanCoalescing: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: InfixOperatorExprSyntax) -> SyntaxVisitorContinueKind {
    guard
      let operatorExpression = node.operator.as(BinaryOperatorExprSyntax.self),
      operatorExpression.operator.text == "??",
      let literal = node.rightOperand.as(BooleanLiteralExprSyntax.self)
    else {
      return .visitChildren
    }
    switch literal.literal.tokenKind {
    case .keyword(.true):
      diagnose(.coalescingToTrue, on: operatorExpression)
    default:
      diagnose(.coalescingToFalse, on: operatorExpression)
    }
    return .visitChildren
  }
}

extension Finding.Message {
  fileprivate static let coalescingToFalse: Finding.Message =
    "`?? false` makes nil mean false; unwrap and state each case, or compare with `== true` (swift-style: Conditions)"

  fileprivate static let coalescingToTrue: Finding.Message =
    "`?? true` makes nil mean true; unwrap and state each case, or compare with `!= false` (swift-style: Conditions)"
}
