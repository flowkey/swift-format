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

/// A declaration doesn't wrap after its `=`; a value whose expression doesn't fit on one line is
/// split into named steps, each on one line.
///
/// A string built with `+` across lines counts as a string literal and may wrap. With
/// `flowkeyStyle.noLineBreakAfterDeclarationEquals`, the pretty printer moves the value up to the
/// `=`; this rule reports the declarations in the source that wrap there.
///
/// Lint: A declaration whose value starts on the line after its `=` yields a lint error.
@_spi(Rules)
public final class NoLineBreakAfterDeclarationEquals: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: PatternBindingSyntax) -> SyntaxVisitorContinueKind {
    guard let initializer = node.initializer, !initializer.value.isStringConcatenation else {
      return .visitChildren
    }
    let wrapsAfterEquals =
      initializer.value.leadingTrivia.containsNewlines || initializer.equal.trailingTrivia.containsNewlines
    if wrapsAfterEquals {
      diagnose(.splitIntoNamedSteps, on: initializer.equal)
    }
    return .visitChildren
  }
}

extension Finding.Message {
  fileprivate static let splitIntoNamedSteps: Finding.Message =
    "a declaration doesn't wrap after '='; keep the value on this line or split it into named steps (swift-style: Calls)"
}
