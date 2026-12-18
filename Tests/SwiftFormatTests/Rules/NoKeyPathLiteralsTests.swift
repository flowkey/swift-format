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

final class NoKeyPathLiteralsTests: LintOrFormatRuleTestCase {
  private var configuration: Configuration {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.embeddedPaths = ["Sources/Core"]
    return configuration
  }

  func testKeyPathsInEmbeddedFilesAreReported() {
    let message =
      "Embedded Swift cannot compile key path literals; write a closure such as '{ $0.member }' (swift-style: Closures)"
    assertLint(
      NoKeyPathLiterals.self,
      """
      let ids = songs.map(1️⃣\\.id)
      let path = 2️⃣\\Song.title
      let ids = songs.map { $0.id }
      """,
      findings: [
        FindingSpec("1️⃣", message: message),
        FindingSpec("2️⃣", message: message),
      ],
      configuration: configuration,
      fileURL: URL(fileURLWithPath: "/repository/Sources/Core/Song.swift")
    )
  }

  func testOtherFilesMayUseKeyPaths() {
    assertLint(
      NoKeyPathLiterals.self,
      """
      let ids = songs.map(\\.id)
      """,
      findings: [],
      configuration: configuration,
      fileURL: URL(fileURLWithPath: "/repository/Sources/CoreServer/Song.swift")
    )
  }
}
