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

final class NoDefaultArgumentValuesTests: LintOrFormatRuleTestCase {
  private func configuration(allowList: String?) throws -> Configuration {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.defaultArgumentPaths = ["Sources"]
    if let allowList {
      let listURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("default-arguments-\(UUID().uuidString).txt")
      try allowList.write(to: listURL, atomically: true, encoding: .utf8)
      configuration.flowkeyStyle.defaultArgumentAllowListFile = listURL.path
    }
    return configuration
  }

  func testDefaultsAreReported() throws {
    assertLint(
      NoDefaultArgumentValues.self,
      """
      func load(id: Int, limit: Int 1️⃣= 10) {}
      struct Cache {
        init?(capacity: Int 2️⃣= 5) {}
        subscript(index: Int, clamped: Bool 3️⃣= false) -> Int { 0 }
        func get(_ key: String) -> Int { 0 }
      }
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message: "'func load' has a default argument value; pass the argument at every call (swift-style: Calls)"
        ),
        FindingSpec(
          "2️⃣",
          message: "'init?' has a default argument value; pass the argument at every call (swift-style: Calls)"
        ),
        FindingSpec(
          "3️⃣",
          message: "'subscript' has a default argument value; pass the argument at every call (swift-style: Calls)"
        ),
      ],
      configuration: try configuration(allowList: nil),
      fileURL: URL(fileURLWithPath: "/repository/Sources/Module/File.swift")
    )
  }

  func testAllowListedDeclarationsPassAndStaleEntriesAreReported() throws {
    assertLint(
      NoDefaultArgumentValues.self,
      """
      1️⃣func load(id: Int, limit: Int = 10) {}
      func store(id: Int, limit: Int 2️⃣= 10) {}
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message:
            "'init' is allow-listed for default argument values but has none; remove it from the allow-list"
        ),
        FindingSpec(
          "2️⃣",
          message: "'func store' has a default argument value; pass the argument at every call (swift-style: Calls)"
        ),
      ],
      configuration: try configuration(
        allowList: """
          Sources/Module/File.swift func load
          Sources/Module/File.swift init
          Sources/Module/Other.swift func store

          """
      ),
      fileURL: URL(fileURLWithPath: "/repository/Sources/Module/File.swift")
    )
  }

  func testFilesOutsideTheConfiguredPathsAreNotChecked() throws {
    assertLint(
      NoDefaultArgumentValues.self,
      """
      func load(id: Int, limit: Int = 10) {}
      """,
      findings: [],
      configuration: try configuration(allowList: nil),
      fileURL: URL(fileURLWithPath: "/repository/Tests/ModuleTests/File.swift")
    )
  }

  func testPathsUnderTheCurrentDirectoryAreMatchedFromItsStart() throws {
    let currentDirectory = FileManager.default.currentDirectoryPath
    assertLint(
      NoDefaultArgumentValues.self,
      """
      func load(id: Int, limit: Int = 10) {}
      """,
      findings: [],
      configuration: try configuration(allowList: nil),
      fileURL: URL(fileURLWithPath: currentDirectory + "/Harness/Sources/Tool/File.swift")
    )
    assertLint(
      NoDefaultArgumentValues.self,
      """
      func load(id: Int, limit: Int 1️⃣= 10) {}
      """,
      findings: [
        FindingSpec(
          "1️⃣",
          message: "'func load' has a default argument value; pass the argument at every call (swift-style: Calls)"
        )
      ],
      configuration: try configuration(allowList: nil),
      fileURL: URL(fileURLWithPath: currentDirectory + "/Sources/Tool/File.swift")
    )
  }
}
