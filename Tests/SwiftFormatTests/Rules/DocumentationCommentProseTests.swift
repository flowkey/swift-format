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


@_spi(Rules) import SwiftFormat
import _SwiftFormatTestSupport

final class DocumentationCommentProseTests: LintOrFormatRuleTestCase {
  func testLabelColonClausesAndSemicolonChainsAreReported() {
    let message =
      "write this doc comment in plain sentences, without label-colon clauses or chains of semicolons; put parallel items in a list (swift-style: Comments)"
    assertLint(
      DocumentationCommentProse.self,
      """
      1️⃣/// The pick as its view: a song group as a group; a course as a course.
      let pick = 1

      /// A summary.
      ///
      2️⃣/// It loads; it caches; it returns.
      let loader = 2
      """,
      findings: [
        FindingSpec("1️⃣", message: message),
        FindingSpec("2️⃣", message: message),
      ]
    )
  }

  func testPlainSentencesListsAndCodePass() {
    assertLint(
      DocumentationCommentProse.self,
      """
      /// The text searched for, lowercased and trimmed; nil when there is none.
      ///
      /// - Parameter id: the id; the key; the name.
      /// - Returns: one; two; three.
      ///
      /// ```
      /// let a = 1; let b = 2; let c = 3
      /// ```
      ///
      /// Uses `a; b; c` and the step: one.
      let value = 1
      """,
      findings: []
    )
  }
}
