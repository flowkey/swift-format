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

/// An eager transform that builds a collection (`map`, `filter`, `sorted`, …) is not read through
/// a further member access in the same chain, because that builds a throwaway collection.
///
/// `songs.filter { $0.isValid }.count` copies the matching songs only to count them; `.lazy`, or a
/// single pass such as `count(where:)`, `first(where:)` or `reduce(into:)`, does the same work
/// without the copy. Transforms may otherwise chain freely: a chain after `.lazy` is accepted, and
/// so is a transform whose result is returned, assigned, passed as an argument or iterated. A
/// transform followed by `?.` is taken to be `Optional`'s, since a collection transform never
/// returns an optional. The method names that count as transforms are set in `flowkeyStyle`.
///
/// Lint: A transform whose result is the base of a further member access yields a lint error.
@_spi(Rules)
public final class NoIntermediateCollections: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
    guard
      let transform = node.calledExpression.as(MemberAccessExprSyntax.self),
      context.configuration.flowkeyStyle.intermediateCollectionTransforms.contains(transform.declName.baseName.text),
      let consumer = node.parent?.as(MemberAccessExprSyntax.self),
      consumer.base.map(Syntax.init) == Syntax(node),
      !hasLazyBelow(transform.base)
    else {
      return .visitChildren
    }
    diagnose(
      .intermediateCollection(
        transform: transform.declName.baseName.text,
        consumer: consumer.declName.baseName.text
      ),
      on: transform.declName
    )
    return .visitChildren
  }

  /// Whether `.lazy` appears earlier in the chain that ends in `expression`.
  private func hasLazyBelow(_ expression: ExprSyntax?) -> Bool {
    var link = expression
    while let current = link {
      if let memberAccess = current.as(MemberAccessExprSyntax.self) {
        if memberAccess.declName.baseName.text == "lazy" {
          return true
        }
        link = memberAccess.base
      } else if let call = current.as(FunctionCallExprSyntax.self) {
        link = call.calledExpression
      } else if let optionalChaining = current.as(OptionalChainingExprSyntax.self) {
        link = optionalChaining.expression
      } else if let forceUnwrap = current.as(ForceUnwrapExprSyntax.self) {
        link = forceUnwrap.expression
      } else {
        return false
      }
    }
    return false
  }
}

extension Finding.Message {
  fileprivate static func intermediateCollection(transform: String, consumer: String) -> Finding.Message {
    let collection = transform.hasSuffix("Values") ? "a dictionary" : "an array"
    return """
      `\(transform)` builds \(collection) that `.\(consumer)` only reads; use `.lazy` or a single pass such as \
      `first(where:)` / `count(where:)` / `reduce(into:)` (swift-style: Values over mutation)
      """
  }
}
