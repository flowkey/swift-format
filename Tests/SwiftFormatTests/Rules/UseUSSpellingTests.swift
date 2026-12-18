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

final class UseUSSpellingTests: LintOrFormatRuleTestCase {
  func testBritishSpellingsInNamesAndCommentsAreReported() {
    assertLint(
      UseUSSpelling.self,
      """
      1️⃣// The background colour, and its colours.
      let 2️⃣favouriteColour = 1
      func 3️⃣normaliseName(_ 4️⃣centred: Bool) {}
      let 7️⃣centring = 1
      let 8️⃣normalisation = 1
      5️⃣/// Behavioural details.
      enum Status { case 6️⃣cancelled }
      """,
      findings: [
        FindingSpec("1️⃣", message: "use US spelling 'color' instead of 'colour' (swift-style: Names)"),
        FindingSpec("2️⃣", message: "use US spelling 'favor' instead of 'favour' (swift-style: Names)"),
        FindingSpec("2️⃣", message: "use US spelling 'color' instead of 'colour' (swift-style: Names)"),
        FindingSpec("3️⃣", message: "use US spelling 'normalize' instead of 'normalise' (swift-style: Names)"),
        FindingSpec("4️⃣", message: "use US spelling 'center' instead of 'centre' (swift-style: Names)"),
        FindingSpec("5️⃣", message: "use US spelling 'behavior' instead of 'behaviour' (swift-style: Names)"),
        FindingSpec("6️⃣", message: "use US spelling 'canceled' instead of 'cancelled' (swift-style: Names)"),
        FindingSpec("7️⃣", message: "use US spelling 'center' instead of 'centre' (swift-style: Names)"),
        FindingSpec("8️⃣", message: "use US spelling 'normalize' instead of 'normalise' (swift-style: Names)"),
      ]
    )
  }

  func testUSSpellingsAndUsesOfOtherAPIsPass() {
    assertLint(
      UseUSSpelling.self,
      """
      // The color, its behavior, and the center.
      let favoriteColor = theme.backgroundColour
      func normalizeName(_ isCentered: Bool) {}
      // The central region is eu-central-1.
      let centralRegion = "eu-central-1"
      """,
      findings: []
    )
  }
}
