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

final class NoAbbreviatedNamesTests: LintOrFormatRuleTestCase {
  func testAbbreviatedNamesAreReported() {
    assertLint(
      NoAbbreviatedNames.self,
      """
      let 1️⃣buf = [UInt8]()
      let 2️⃣songIdx = 0
      func run(3️⃣ctx: Context, 4️⃣n: Int) {}
      for 5️⃣tmp in values {}
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message: "'buf' abbreviates 'buf'; name it in full words, such as 'buffer' (swift-style: Names)"
        ),
        FindingSpec(
          "2️⃣",
          message: "'songIdx' abbreviates 'idx'; name it in full words, such as 'index' (swift-style: Names)"
        ),
        FindingSpec(
          "3️⃣",
          message: "'ctx' abbreviates 'ctx'; name it in full words, such as 'context' (swift-style: Names)"
        ),
        FindingSpec(
          "4️⃣",
          message: "'n' abbreviates 'n'; name it in full words, such as 'count' (swift-style: Names)"
        ),
        FindingSpec(
          "5️⃣",
          message: "'tmp' abbreviates 'tmp'; name it in full words, such as 'temporary' (swift-style: Names)"
        ),
      ]
    )
  }

  func testFullNamesDomainLettersAndAllowedNamesPass() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.allowedNames = ["ptr"]
    assertLint(
      NoAbbreviatedNames.self,
      """
      let buffer = [UInt8]()
      let x = 0, y = 0, t = 0
      for i in 0..<3 {}
      let ptr = base
      let strategy = context.buf
      let i18n = "", nValue = 0
      """,
      findings: [],
      configuration: configuration
    )
  }
}
