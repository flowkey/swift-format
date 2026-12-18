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


import SwiftFormat
@_spi(Testing) import _SwiftFormatTestSupport

final class FlowkeyConditionLayoutTests: PrettyPrintTestCase {
  private var configuration: Configuration {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.conditionKeywordOnOwnLine = true
    configuration.lineBreakBeforeEachArgument = true
    return configuration
  }

  func testConditionsThatDoNotFitPutTheKeywordAndBraceOnTheirOwnLines() {
    let input =
      """
      if a, b {
        x()
      }
      if oldProgress != progress, let lesson = try await completedLesson(id: lessonID, containing: slide) {
        x()
      } else if short {
        y()
      }
      guard let something = somethingLong(), let otherThing = another() else {
        return
      }
      while let next = iterator.next(), next.isLongEnoughToWrap, count < 10 {
        z()
      }

      """
    let expected =
      """
      if a, b {
        x()
      }
      if
        oldProgress != progress,
        let lesson = try await completedLesson(
          id: lessonID,
          containing: slide
        )
      {
        x()
      } else if short {
        y()
      }
      guard
        let something = somethingLong(),
        let otherThing = another()
      else {
        return
      }
      while
        let next = iterator.next(),
        next.isLongEnoughToWrap,
        count < 10
      {
        z()
      }

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 50, configuration: configuration)
  }

  func testConditionsWrittenOverSeveralLinesKeepOneClausePerLine() {
    let input =
      """
      guard a,
        b else {
        return
      }
      if
        a,
        b
      {
        x()
      }

      """
    let expected =
      """
      guard
        a,
        b
      else {
        return
      }
      if
        a,
        b
      {
        x()
      }

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 50, configuration: configuration)
  }

  func testUpstreamLayoutWhenOff() {
    let input =
      """
      guard let something = somethingLong(), let otherThing = another() else {
        return
      }

      """
    let expected =
      """
      guard let something = somethingLong(),
        let otherThing = another()
      else {
        return
      }

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 50)
  }
}

final class FlowkeyDeclarationWrapTests: PrettyPrintTestCase {
  func testValueStaysOnTheLineOfItsEquals() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.noLineBreakAfterDeclarationEquals = true
    configuration.lineBreakBeforeEachArgument = true
    let input =
      """
      let progressValue =
        try slideDocument.first(named: Keys.progress, in: bytes)
      let document =
        "query { a }"
        + "b"
      let x = someCondition ? someLongValueExpression : anotherLongValueExpression
      let keys = \"""
        {"keys": []}
        \"""

      """
    let expected =
      """
      let progressValue = try slideDocument.first(
        named: Keys.progress,
        in: bytes
      )
      let document =
        "query { a }"
        + "b"
      let x = someCondition
        ? someLongValueExpression
        : anotherLongValueExpression
      let keys = \"""
        {"keys": []}
        \"""

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 50, configuration: configuration)
  }

  func testFunctionTypeStaysOnTheLineOfItsColon() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.noLineBreakAfterTypeAnnotationColon = true
    configuration.flowkeyStyle.functionTypeParametersOnePerLine = true
    configuration.lineBreakBeforeEachArgument = true
    let input =
      """
      let verifyPassword: @Sendable (_ password: String, _ storedHash: String?) async throws -> Bool
      let countAttempt: @Sendable (String, Int) async throws(DataSourceError) -> String?

      """
    let expected =
      """
      let verifyPassword: @Sendable (
        _ password: String,
        _ storedHash: String?
      ) async throws -> Bool
      let countAttempt: @Sendable (
        String,
        Int
      ) async throws(DataSourceError) -> String?

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 60, configuration: configuration)
  }
}

final class FlowkeyParagraphSpacingTests: PrettyPrintTestCase {
  func testBlankLineAfterMultilineStatements() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.blankLineAfterMultilineStatements = true
    let input =
      """
      struct A {
        func f() {
          let device = VulkanDevice {
            configure($0)
          }
          let queueIndex = 0
          let isValidated = true
          if a {
            b()
          }
          // A comment.
          return c
        }
        var b: Int
      }

      """
    let expected =
      """
      struct A {
        func f() {
          let device = VulkanDevice {
            configure($0)
          }

          let queueIndex = 0
          let isValidated = true
          if a {
            b()
          }

          // A comment.
          return c
        }

        var b: Int
      }

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 100, configuration: configuration)
  }

  func testBlankLineBeforeDocumentationComments() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.blankLineBeforeDocumentationComments = true
    let input =
      """
      struct A {
        /// First.
        var a: Int
        /// Second.
        var b: Int
        // A note.
        /// Third.
        var c: Int
        #if DEBUG
        /// Fourth.
        var d: Int
        #endif
      }

      """
    let expected =
      """
      struct A {
        /// First.
        var a: Int

        /// Second.
        var b: Int
        // A note.

        /// Third.
        var c: Int
        #if DEBUG
        /// Fourth.
        var d: Int
        #endif
      }

      """
    var unindentedConfiguration = configuration
    unindentedConfiguration.indentConditionalCompilationBlocks = false
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 100, configuration: unindentedConfiguration)
  }

  func testSwitchCasesAreSpacedBySize() {
    var configuration = Configuration.forTesting
    configuration.flowkeyStyle.switchCaseBlankLines = true
    let input =
      """
      switch input {
      case .first: return 1

      case .second: return 2
      case .third(let size):
        return size
      case .fourth: return 4
      case .fifth:
        return 5

      }

      """
    let expected =
      """
      switch input {
      case .first: return 1
      case .second: return 2

      case .third(let size):
        return size

      case .fourth: return 4

      case .fifth:
        return 5
      }

      """
    assertPrettyPrintEqual(input: input, expected: expected, linelength: 100, configuration: configuration)
  }

  func testSpacingIsUnchangedWhenOff() {
    let input =
      """
      func f() {
        let device = VulkanDevice {
          configure($0)
        }
        /// Doc.
        let queueIndex = 0
        switch input {
        case .first: return 1

        case .second:
          return 2
        case .third: return 3
        }
      }

      """
    assertPrettyPrintEqual(input: input, expected: input, linelength: 100)
  }
}
