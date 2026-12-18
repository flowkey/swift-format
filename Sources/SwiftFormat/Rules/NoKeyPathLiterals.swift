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

/// Code that builds for Embedded Swift has no key path literals, which Embedded Swift cannot
/// compile; `{ $0.member }` replaces `\.member`.
///
/// Only files under `flowkeyStyle.embeddedPaths` are checked; with no paths, no file is.
///
/// Lint: A key path literal in an Embedded file yields a lint error.
@_spi(Rules)
public final class NoKeyPathLiterals: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: SourceFileSyntax) -> SyntaxVisitorContinueKind {
    let style = context.configuration.flowkeyStyle
    if style.embeddedPaths.isEmpty || !style.contains(context.fileURL, in: style.embeddedPaths) {
      return .skipChildren
    }
    return .visitChildren
  }

  public override func visit(_ node: KeyPathExprSyntax) -> SyntaxVisitorContinueKind {
    diagnose(.useClosure, on: node)
    return .visitChildren
  }
}

extension Finding.Message {
  fileprivate static let useClosure: Finding.Message =
    "Embedded Swift cannot compile key path literals; write a closure such as '{ $0.member }' (swift-style: Closures)"
}
