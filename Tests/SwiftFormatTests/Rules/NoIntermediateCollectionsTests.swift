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

final class NoIntermediateCollectionsTests: LintOrFormatRuleTestCase {
  private func message(_ transform: String, _ consumer: String, _ collection: String) -> String {
    "`\(transform)` builds \(collection) that `.\(consumer)` only reads; use `.lazy` or a single pass such as "
      + "`first(where:)` / `count(where:)` / `reduce(into:)` (swift-style: Values over mutation)"
  }

  func testTransformsReadThroughAMemberAreReported() {
    assertLint(
      NoIntermediateCollections.self,
      """
      let a = songs.1️⃣filter { $0.isValid }.count
      let b = songs.2️⃣map { $0.duration }.reduce(0, +)
      let c = songs.3️⃣compactMap { $0.id }.first
      let d = songs.4️⃣sorted().first
      let e = names.5️⃣map { $0.uppercased() }.joined(separator: ", ")
      let f = songs.6️⃣map { $0.id }.7️⃣filter { $0.isValid }.isEmpty
      let g = try scores.8️⃣mapValues { $0 * 2 }.keys
      """,
      findings: [
        FindingSpec("1️⃣", message: message("filter", "count", "an array")),
        FindingSpec("2️⃣", message: message("map", "reduce", "an array")),
        FindingSpec("3️⃣", message: message("compactMap", "first", "an array")),
        FindingSpec("4️⃣", message: message("sorted", "first", "an array")),
        FindingSpec("5️⃣", message: message("map", "joined", "an array")),
        FindingSpec("6️⃣", message: message("map", "filter", "an array")),
        FindingSpec("7️⃣", message: message("filter", "isEmpty", "an array")),
        FindingSpec("8️⃣", message: message("mapValues", "keys", "a dictionary")),
      ]
    )
  }

  func testLazyChainsAndConsumedResultsAreAccepted() {
    assertLint(
      NoIntermediateCollections.self,
      """
      let a = songs.lazy.map { $0.id }.filter { $0.isValid }.first
      let b = songs.map { $0.id }
      let c = songs.reversed().first
      func identifiers() -> [ID] {
        return songs.map { $0.id }
      }
      identifiers = songs.filter { $0.isValid }
      play(songs.map { $0.id })
      for identifier in songs.map({ $0.id }) {}
      let d = value?.map { $0 + 1 } ?? 0
      let e = value.flatMap { lookup($0) }?.name
      """,
      findings: []
    )
  }

  func testTheTransformNamesAreConfigurable() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.intermediateCollectionTransforms = ["reversed"]
    assertLint(
      NoIntermediateCollections.self,
      """
      let a = scores.1️⃣reversed().first
      let b = songs.map { $0.id }.count
      """,
      findings: [FindingSpec("1️⃣", message: message("reversed", "first", "an array"))],
      configuration: configuration
    )
  }
}
