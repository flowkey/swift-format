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

/// Labelled closures are written as arguments with their label, never as trailing closures; only
/// an unlabelled final closure may trail.
///
/// Lint: A call with labelled trailing closures (`f { } completion: { }`) yields a lint error. The
/// first trailing closure's label is not in the source, so the call cannot be rewritten without
/// the callee's declaration.
@_spi(Rules)
public final class NoLabelledTrailingClosures: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
    for closure in node.additionalTrailingClosures {
      diagnose(.passWithLabel(closure.label.text), on: closure.label)
    }
    return .visitChildren
  }

  public override func visit(_ node: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
    for closure in node.additionalTrailingClosures {
      diagnose(.passWithLabel(closure.label.text), on: closure.label)
    }
    return .visitChildren
  }
}

extension Finding.Message {
  fileprivate static func passWithLabel(_ label: String) -> Finding.Message {
    "pass the closure '\(label):' inside the argument list with its label, not as a trailing closure (swift-style: Closures)"
  }
}
