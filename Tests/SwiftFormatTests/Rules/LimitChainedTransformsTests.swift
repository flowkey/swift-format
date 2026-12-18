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

final class LimitChainedTransformsTests: LintOrFormatRuleTestCase {
  func testChainsOverTheLimitAreReported() {
    assertLint(
      LimitChainedTransforms.self,
      """
      let a = songs.map { $0.id }.filter { $0.isValid }
      let b = 1️⃣songs.map { $0.id }.filter { $0.isValid }.sorted()
      let c = try 2️⃣songs.compactMap { $0 }.lazy.filter { $0 }.first?.map { $0 }
      let d = songs.map { $0.id }.first { $0.isValid }
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message: "3 chained transforms; use at most 2 and name the steps (swift-style: Closures)"
        ),
        FindingSpec(
          "2️⃣",
          message: "3 chained transforms; use at most 2 and name the steps (swift-style: Closures)"
        ),
      ]
    )
  }

  func testTransformInsideATransformsClosureIsReported() {
    assertLint(
      LimitChainedTransforms.self,
      """
      let a = groups.flatMap 1️⃣{ group in group.songs.map { $0.id } }
      let b = groups.map(2️⃣{ $0.songs.filter { $0.isValid } })
      let c = groups.map { $0.songs.first { $0.isValid } }
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message:
            "a transform's closure holds another transform; name the inner step or extract a helper (swift-style: Closures)"
        ),
        FindingSpec(
          "2️⃣",
          message:
            "a transform's closure holds another transform; name the inner step or extract a helper (swift-style: Closures)"
        ),
      ]
    )
  }

  func testTheLimitIsConfigurable() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.maximumChainedTransforms = 1
    assertLint(
      LimitChainedTransforms.self,
      """
      let a = 1️⃣songs.map { $0.id }.filter { $0.isValid }
      """,
      findings: [
        FindingSpec("1️⃣", message: "2 chained transforms; use at most 1 and name the steps (swift-style: Closures)")
      ],
      configuration: configuration
    )
  }
}
