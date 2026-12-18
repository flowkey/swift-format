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

/// An expression chains at most a configured number of sequence transforms (`map`, `filter`,
/// `flatMap`, …), and no transform's closure holds another transform.
///
/// Longer chains become named values, one step per line, or a small helper whose name says what it
/// returns. The limit and the method names that count as transforms are set in `flowkeyStyle`.
///
/// Lint: A chain with too many transforms, or a transform inside another transform's closure,
/// yields a lint error.
@_spi(Rules)
public final class LimitChainedTransforms: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
    guard isTransform(node) else {
      return .visitChildren
    }
    if !hasTransformAbove(node) {
      let maximum = context.configuration.flowkeyStyle.maximumChainedTransforms
      let count = transformCount(from: node)
      if count > maximum {
        diagnose(.tooManyTransforms(count: count, maximum: maximum), on: node)
      }
    }
    for closure in closures(of: node) where containsTransform(closure) {
      diagnose(.nestedTransform, on: closure)
    }
    return .visitChildren
  }

  private func transformName(of call: FunctionCallExprSyntax) -> String? {
    call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
  }

  private func isTransform(_ call: FunctionCallExprSyntax) -> Bool {
    guard let name = transformName(of: call) else {
      return false
    }
    return context.configuration.flowkeyStyle.transformNames.contains(name)
  }

  /// The expression a chain link is called on: `a.map { }` gives `a`.
  private func base(of expression: ExprSyntax) -> ExprSyntax? {
    if let call = expression.as(FunctionCallExprSyntax.self) {
      return call.calledExpression.as(MemberAccessExprSyntax.self)?.base ?? nil
    }
    if let memberAccess = expression.as(MemberAccessExprSyntax.self) {
      return memberAccess.base
    }
    if let optionalChaining = expression.as(OptionalChainingExprSyntax.self) {
      return optionalChaining.expression
    }
    if let forceUnwrap = expression.as(ForceUnwrapExprSyntax.self) {
      return forceUnwrap.expression
    }
    if let tryExpression = expression.as(TryExprSyntax.self) {
      return tryExpression.expression
    }
    if let awaitExpression = expression.as(AwaitExprSyntax.self) {
      return awaitExpression.expression
    }
    return nil
  }

  private func transformCount(from call: FunctionCallExprSyntax) -> Int {
    var count = 0
    var link: ExprSyntax? = ExprSyntax(call)
    while let expression = link {
      if let linkCall = expression.as(FunctionCallExprSyntax.self), isTransform(linkCall) {
        count += 1
      }
      link = base(of: expression)
    }
    return count
  }

  /// Whether a transform later in the same chain calls on this one, so that it reports the chain.
  private func hasTransformAbove(_ call: FunctionCallExprSyntax) -> Bool {
    var current = Syntax(call)
    while let parent = current.parent, chains(parent, on: current) {
      if let parentCall = parent.as(FunctionCallExprSyntax.self), isTransform(parentCall) {
        return true
      }
      current = parent
    }
    return false
  }

  /// Whether `parent` continues the chain that `child` is part of.
  private func chains(_ parent: Syntax, on child: Syntax) -> Bool {
    switch parent.as(SyntaxEnum.self) {
    case .memberAccessExpr(let memberAccess): return memberAccess.base.map(Syntax.init) == child
    case .functionCallExpr(let parentCall): return Syntax(parentCall.calledExpression) == child
    case .optionalChainingExpr, .forceUnwrapExpr, .tryExpr, .awaitExpr: return true
    default: return false
    }
  }

  private func closures(of call: FunctionCallExprSyntax) -> [ClosureExprSyntax] {
    var closures = call.arguments.compactMap { $0.expression.as(ClosureExprSyntax.self) }
    if let trailingClosure = call.trailingClosure {
      closures.append(trailingClosure)
    }
    closures += call.additionalTrailingClosures.map(\.closure)
    return closures
  }

  private func containsTransform(_ closure: ClosureExprSyntax) -> Bool {
    final class Finder: SyntaxVisitor {
      let isTransform: (FunctionCallExprSyntax) -> Bool
      var found = false

      init(isTransform: @escaping (FunctionCallExprSyntax) -> Bool) {
        self.isTransform = isTransform
        super.init(viewMode: .sourceAccurate)
      }

      override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if isTransform(node) {
          found = true
          return .skipChildren
        }
        return .visitChildren
      }
    }
    let finder = Finder(isTransform: { self.isTransform($0) })
    finder.walk(closure.statements)
    return finder.found
  }
}

extension Finding.Message {
  fileprivate static func tooManyTransforms(count: Int, maximum: Int) -> Finding.Message {
    "\(count) chained transforms; use at most \(maximum) and name the steps (swift-style: Closures)"
  }

  fileprivate static let nestedTransform: Finding.Message =
    "a transform's closure holds another transform; name the inner step or extract a helper (swift-style: Closures)"
}
