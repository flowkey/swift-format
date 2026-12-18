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

final class NoBooleanCoalescingTests: LintOrFormatRuleTestCase {
  private let falseMessage =
    "`?? false` makes nil mean false; unwrap and state each case, or compare with `== true` (swift-style: Conditions)"
  private let trueMessage =
    "`?? true` makes nil mean true; unwrap and state each case, or compare with `!= false` (swift-style: Conditions)"

  func testBooleanCoalescingIsReported() {
    assertLint(
      NoBooleanCoalescing.self,
      """
      if x?.flag 1️⃣?? false { return }
      guard !(a?.isEmpty 2️⃣?? true) else { return }
      let isLarge = opt.map { $0 > 1 } 3️⃣?? true
      func f() -> Bool { return x?.flag 4️⃣?? false }
      check(first 5️⃣?? second 6️⃣?? false && other)
      """,
      findings: [
        FindingSpec("1️⃣", message: falseMessage),
        FindingSpec("2️⃣", message: trueMessage),
        FindingSpec("3️⃣", message: trueMessage),
        FindingSpec("4️⃣", message: falseMessage),
        FindingSpec("6️⃣", message: falseMessage),
      ]
    )
  }

  func testOtherCoalescingAndComparisonsAreAccepted() {
    assertLint(
      NoBooleanCoalescing.self,
      """
      let count = x?.count ?? 0
      let items = x?.items ?? []
      let flag = x?.flag ?? someBool
      if x?.flag == true { return }
      if x?.flag != false { return }
      let both = true && false
      """,
      findings: []
    )
  }
}
