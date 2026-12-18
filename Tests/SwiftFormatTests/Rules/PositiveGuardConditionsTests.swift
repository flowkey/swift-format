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

final class PositiveGuardConditionsTests: LintOrFormatRuleTestCase {
  func testNegatedClausesAreReported() {
    let message = "guard conditions are positive; write this check as an 'if' (swift-style: Conditions)"
    assertLint(
      PositiveGuardConditions.self,
      """
      guard 1️⃣x != y else { return }
      guard 2️⃣!items.isEmpty else { return }
      guard let value, 3️⃣value.isValid == false else { return }
      guard a, 4️⃣(b != c) && d else { return }
      """,
      findings: [
        FindingSpec("1️⃣", message: message),
        FindingSpec("2️⃣", message: message),
        FindingSpec("3️⃣", message: message),
        FindingSpec("4️⃣", message: message),
      ]
    )
  }

  func testPositiveClausesBindingsAndClosuresAreAccepted() {
    assertLint(
      PositiveGuardConditions.self,
      """
      guard x == y, items.isEmpty, x !== y else { return }
      guard let value = optional, case .some(let other) = value else { return }
      guard let value = items.first(where: { $0 != 0 }) else { return }
      guard items.contains(where: { !$0.isEmpty }) else { return }
      if !items.isEmpty { return }
      """,
      findings: []
    )
  }
}
