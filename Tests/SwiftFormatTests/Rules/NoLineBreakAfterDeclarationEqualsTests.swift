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

final class NoLineBreakAfterDeclarationEqualsTests: LintOrFormatRuleTestCase {
  func testWrapsAfterEqualsAreReported() {
    assertLint(
      NoLineBreakAfterDeclarationEquals.self,
      """
      let progress 1️⃣=
          try document.first(named: key, in: bytes)
      let document =
          "query {"
          + " songs }"
      let value = compute(
          argument
      )
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message:
            "a declaration doesn't wrap after '='; keep the value on this line or split it into named steps (swift-style: Calls)"
        )
      ]
    )
  }
}
