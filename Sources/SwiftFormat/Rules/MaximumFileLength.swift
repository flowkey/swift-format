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

/// A file holds at most `flowkeyStyle.maximumFileLines` lines (200 by default).
///
/// A file that grows past the limit is split by topic into `Type+Topic.swift` files. Only files
/// under `flowkeyStyle.fileLengthPaths` are checked.
///
/// Lint: A file over the limit yields a lint error.
@_spi(Rules)
public final class MaximumFileLength: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: SourceFileSyntax) -> SyntaxVisitorContinueKind {
    let style = context.configuration.flowkeyStyle
    guard style.contains(context.fileURL, in: style.fileLengthPaths) else {
      return .skipChildren
    }
    var lineCount = 0
    for byte in node.syntaxTextBytes where byte == UInt8(ascii: "\n") {
      lineCount += 1
    }
    if lineCount > style.maximumFileLines {
      diagnose(.splitFile(lineCount: lineCount, maximum: style.maximumFileLines), on: node)
    }
    return .skipChildren
  }
}

extension Finding.Message {
  fileprivate static func splitFile(lineCount: Int, maximum: Int) -> Finding.Message {
    "file has \(lineCount) lines, over the limit of \(maximum); split it by topic into Type+Topic.swift files (swift-style: Files)"
  }
}
