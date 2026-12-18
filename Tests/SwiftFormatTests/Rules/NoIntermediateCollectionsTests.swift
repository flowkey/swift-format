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

  func testOptionalAndResultTransformsAreAccepted() {
    assertLint(
      NoIntermediateCollections.self,
      """
      func account(service: String) -> OAuthAccount? {
        let linkedUserID = state.withLock { state in state.oauth.first { $0.key == service }?.key }
        return linkedUserID.flatMap { accounts.account(userID: $0) }.map { oauthAccount($0) }
      }
      let a = LessonSlideID(slideID).flatMap { content.slideIndex(id: $0) }.map { ($0, progress) }
      let b = ExercisePartID(partID).flatMap { content.partIndex(id: $0) }.map { partIndex in partIndex }
      func plan() -> Result<Plan, Failure> {
        return operation(in: cached)
          .map { operation in operation }
          .mapError { $0 }
      }
      let c = Result { try decode() }.map { $0.value }.get()
      extension StoredDate {
        var timestamp: Timestamp? { javaScriptTime.flatMap { Int64(exactly: $0) }.map { Timestamp($0) } }
      }
      let d = registeredAt?.javaScriptTime.flatMap { Int64(exactly: $0) }.map { Timestamp($0) }
      let e = endpointOverrideVariables[functionVariable].flatMap { environment($0) }.flatMap { endpoint($0) }
      func integer(_ value: AnyValue?) -> Int {
        value.flatMap { number($0) }.flatMap { Int(exactly: $0) } ?? 0
      }
      func integer(_ value: InputValue, in range: ClosedRange<Int>) -> Int? {
        let number: Double? = value.numberValue
        return number.flatMap { Int(exactly: $0) }.flatMap { range.contains($0) ? $0 : nil }
      }
      func placeholderValue(_ name: String) -> String? {
        switch name {
        case "goal": goal.flatMap { Int(exactly: $0) }.map { String($0) }
        default: nil
        }
      }
      let f = templateID.flatMap { templates[$0] }.map { self.merged(onto: $0) } ?? self
      let g = chain.last.flatMap { Data(base64Encoded: $0) }.map { Array($0) } ?? []
      let tokenText = Files.environment("TOKENS_FILE").flatMap { Files.read($0) }.map { String($0) }
      let tokens = tokenText?.split(separator: "\n") ?? []
      let h = songs.first(where: { $0.isValid }).map { $0.id }.map { $0.name }
      let i = scores.max().map { $0 + 1 }.map { $0 * 2 }
      struct Settings {
        var hand: Hand?
        func name() -> String { self.hand.map { $0.name }.map { $0.uppercased() } ?? "" }
      }
      """,
      findings: []
    )
  }

  func testLazyDeclarationsAreAccepted() {
    assertLint(
      NoIntermediateCollections.self,
      """
      func nextChange(publishDates: [Int64?], now: Int64) -> Int64? {
        let windowEnds = publishDates.lazy.compactMap { $0 }
        return windowEnds.filter { $0 > now }.min()
      }
      func lesson(id: String) -> Lesson? {
        let courses = (playlists ?? []).lazy.flatMap { $0.courses ?? [] }
        return courses.flatMap { $0.lessons ?? [] }.first { $0.id == id }
      }
      func guidedSongIDs(_ relevant: [Course]) -> [ID] {
        let guidedSongs = relevant.lazy.flatMap { $0.guidedSongs }.prefix(4)
        return guidedSongs.filter { $0.lastLearnedAt == nil }.map { $0.id }
      }
      func count(_ songs: LazyFilterSequence<[Song]>, _ others: some Sequence<Song>) -> Int {
        songs.map { $0.id }.count + others.map { $0.id }.count
      }
      """,
      findings: []
    )
  }

  func testCollectionsThatLookLikeOptionalsAreReported() {
    assertLint(
      NoIntermediateCollections.self,
      """
      func lesson(id: String, courses: [Course]) -> Lesson? {
        return courses.1️⃣flatMap { $0.lessons ?? [] }.first { $0.id == id }
      }
      func ids(groups: [Group]) -> [ID] {
        groups.2️⃣flatMap { $0.songs }.map { $0.id }
      }
      let a = songs.3️⃣map { $0.id }.first ?? fallback
      let b = user?.songs.4️⃣filter { $0.isValid }.count
      let c = Array(values).5️⃣map { $0 + 1 }.count
      let d = SongSet(values).6️⃣map { $0.id }.count
      func names(_ songs: [Song]?) -> Int {
        guard let songs else { return 0 }
        return songs.7️⃣map { $0.name }.count
      }
      func durations(_ songs: [Song]) -> [Int]? {
        songs.8️⃣map { $0.duration }.map { $0 * 2 }
      }
      let songs: [Song] = []
      let e = songs.9️⃣map { $0.id }.count
      let groups = values.map { $0 }
      let f = groups.🔟flatMap { $0.songs }.map { $0.id }
      """,
      findings: [
        FindingSpec("1️⃣", message: message("flatMap", "first", "an array")),
        FindingSpec("2️⃣", message: message("flatMap", "map", "an array")),
        FindingSpec("3️⃣", message: message("map", "first", "an array")),
        FindingSpec("4️⃣", message: message("filter", "count", "an array")),
        FindingSpec("5️⃣", message: message("map", "count", "an array")),
        FindingSpec("6️⃣", message: message("map", "count", "an array")),
        FindingSpec("7️⃣", message: message("map", "count", "an array")),
        FindingSpec("8️⃣", message: message("map", "map", "an array")),
        FindingSpec("9️⃣", message: message("map", "count", "an array")),
        FindingSpec("🔟", message: message("flatMap", "map", "an array")),
      ]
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
