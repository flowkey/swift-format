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


import Foundation
@_spi(Rules) import SwiftFormat
import _SwiftFormatTestSupport

final class MaximumFileLengthTests: LintOrFormatRuleTestCase {
  func testFilesOverTheLimitAreReported() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.maximumFileLines = 3
    configuration.flowkeyStyle.fileLengthPaths = ["Sources", "Tests"]
    assertLint(
      MaximumFileLength.self,
      """
      1️⃣let a = 1
      let b = 2
      let c = 3
      let d = 4

      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message:
            "file has 4 lines, over the limit of 3; split it by topic into Type+Topic.swift files (swift-style: Files)"
        )
      ],
      configuration: configuration,
      fileURL: URL(fileURLWithPath: "/repository/Tests/ModuleTests/File.swift")
    )
  }

  func testFilesWithinTheLimitOrOutsideThePathsPass() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.maximumFileLines = 3
    configuration.flowkeyStyle.fileLengthPaths = ["Sources"]
    assertLint(
      MaximumFileLength.self,
      """
      let a = 1
      let b = 2
      let c = 3
      let d = 4

      """,
      findings: [],
      configuration: configuration,
      fileURL: URL(fileURLWithPath: "/repository/scripts/Tool.swift")
    )
    assertLint(
      MaximumFileLength.self,
      """
      let a = 1
      let b = 2
      let c = 3

      """,
      findings: [],
      configuration: configuration,
      fileURL: URL(fileURLWithPath: "/repository/Sources/Module/File.swift")
    )
  }
}
