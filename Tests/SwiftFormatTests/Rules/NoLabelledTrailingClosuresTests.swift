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

final class NoLabelledTrailingClosuresTests: LintOrFormatRuleTestCase {
  func testLabelledTrailingClosuresAreReported() {
    assertLint(
      NoLabelledTrailingClosures.self,
      """
      request(url) { response in } 1️⃣failure: { error in }
      request(url, success: { response in }, failure: { error in })
      request(url, failure: { error in }) { response in }
      items.map { $0 }
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message:
            "pass the closure 'failure:' inside the argument list with its label, not as a trailing closure (swift-style: Closures)"
        )
      ]
    )
  }
}
