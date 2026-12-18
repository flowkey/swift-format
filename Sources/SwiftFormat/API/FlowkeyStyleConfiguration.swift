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

/// Settings for flowkey's Swift style: the layout the pretty printer applies and the values the
/// flowkey lint rules read.
///
/// Every layout setting is off by default, so a configuration without a `flowkeyStyle` key formats
/// exactly as upstream swift-format does. The lint rules are opt-in and are enabled in `rules`.
public struct FlowkeyStyleConfiguration: Codable, Equatable {
  /// Whether a statement, declaration or switch case that spans several lines is followed by a
  /// blank line, unless a closing brace follows it.
  public var blankLineAfterMultilineStatements = false

  /// Whether a `///` comment has a blank line before it, unless it opens its block.
  public var blankLineBeforeDocumentationComments = false

  /// Whether switch cases are spaced by their size.
  ///
  /// A case that spans several lines has a blank line before and after it, one-line cases run
  /// together, and there is no blank line before the switch's closing brace.
  public var switchCaseBlankLines = false

  /// Whether an `if`, `guard` or `while` condition list that doesn't fit on one line puts the
  /// keyword alone on its line, each clause on its own indented line, and the `{` (or `else {`) on
  /// its own line under the keyword.
  public var conditionKeywordOnOwnLine = false

  /// Whether the pretty printer keeps a declaration's value on the line of its `=`.
  ///
  /// A string built with `+` keeps the upstream layout.
  public var noLineBreakAfterDeclarationEquals = false

  /// Whether the pretty printer keeps a variable's type on the line of its `:`, so that a function
  /// type that doesn't fit wraps inside its parentheses instead.
  public var noLineBreakAfterTypeAnnotationColon = false

  /// Whether a function type that doesn't fit on one line puts one parameter per line, like a
  /// function's, with its effects and return type after the closing parenthesis.
  public var functionTypeParametersOnePerLine = false

  /// The most lines a file may have, for `MaximumFileLength`.
  public var maximumFileLines = 200

  /// The paths `MaximumFileLength` checks. Empty means every file.
  public var fileLengthPaths: [String] = []

  /// The paths `NoDefaultArgumentValues` checks. Empty means every file.
  public var defaultArgumentPaths: [String] = []

  /// A file listing the declarations that keep their default argument values, one per line as
  /// `path declaration`, where the declaration is `init`, `subscript` or `func name`.
  ///
  /// A relative path is resolved against the current directory.
  public var defaultArgumentAllowListFile: String? = nil

  /// The paths of the code that builds for Embedded Swift, where `NoKeyPathLiterals` forbids key
  /// path literals. Empty means the rule checks no file.
  public var embeddedPaths: [String] = []

  /// Whether `NeverForceUnwrap` accepts a failable initializer of a string literal, such as `ID("abc")!`.
  ///
  /// Such a literal sits in a fixed table in the sources, and a unit test that reads the table fails on a
  /// malformed one, so it can never trap at run time.
  public var allowsForceUnwrapOfLiteralInitializers = false

  /// The most chained sequence transforms one expression may hold, for `LimitChainedTransforms`.
  public var maximumChainedTransforms = 2

  /// The method names `LimitChainedTransforms` counts as sequence transforms.
  public var transformNames: [String] = [
    "map", "filter", "flatMap", "compactMap", "sorted", "reduce", "reversed", "joined", "mapValues",
    "compactMapValues", "shuffled",
  ]

  /// British spellings and their US replacements, for `UseUSSpelling`.
  ///
  /// A key matches a word of a comment or identifier, case-insensitively, as written or with an
  /// ending such as `s`, `ed`, `ing`, `al` or `ite` (`colours`, `behavioural`, `favourite`). A key
  /// ending in `e` also matches with the `e` dropped before the ending (`normalising`).
  public var britishSpellings: [String: String] = [
    "colour": "color", "behaviour": "behavior", "favour": "favor", "licence": "license",
    "cancelled": "canceled", "cancelling": "canceling", "centre": "center", "catalogue": "catalog",
    "honour": "honor", "labelled": "labeled", "labelling": "labeling", "modelled": "modeled",
    "modelling": "modeling", "travelled": "traveled", "travelling": "traveling",
    "initialise": "initialize", "normalise": "normalize", "serialise": "serialize",
    "optimise": "optimize", "organise": "organize", "recognise": "recognize", "authorise": "authorize",
    "finalise": "finalize", "synchronise": "synchronize", "specialise": "specialize",
    "materialise": "materialize", "prioritise": "prioritize", "summarise": "summarize",
    "customise": "customize", "minimise": "minimize", "maximise": "maximize", "utilise": "utilize",
    "visualise": "visualize", "neighbour": "neighbor", "flavour": "flavor", "humour": "humor",
    "rumour": "rumor", "harbour": "harbor", "armour": "armor", "endeavour": "endeavor",
    "metre": "meter", "litre": "liter", "fibre": "fiber", "theatre": "theater", "grey": "gray",
    "defence": "defense", "offence": "offense", "judgement": "judgment",
    "acknowledgement": "acknowledgment", "jewellery": "jewelry", "cheque": "check",
    "aluminium": "aluminum", "artefact": "artifact", "speciality": "specialty",
  ]

  /// Abbreviated names and the full words that replace them, for `NoAbbreviatedNames`. A key
  /// matches a whole name or a word of a camel-case or snake-case name.
  public var abbreviations: [String: String] = [
    "buf": "buffer", "ctx": "context", "idx": "index", "cfg": "configuration", "tmp": "temporary",
    "n": "count", "cnt": "count", "len": "length", "str": "string", "num": "number", "arr": "array",
    "dict": "dictionary", "msg": "message", "err": "error", "val": "value", "obj": "object",
    "elem": "element", "ptr": "pointer", "addr": "address", "pos": "position", "prev": "previous",
    "cur": "current", "curr": "current", "src": "source", "dst": "destination", "fn": "function",
    "cb": "callback", "mgr": "manager", "impl": "implementation", "pwd": "password",
    "req": "request", "resp": "response", "j": "a named index", "k": "a named index",
  ]

  /// Names that `NoAbbreviatedNames` accepts although they match an entry in `abbreviations`.
  public var allowedNames: [String] = []

  public init() {}

  private enum CodingKeys: CodingKey {
    case blankLineAfterMultilineStatements
    case blankLineBeforeDocumentationComments
    case switchCaseBlankLines
    case conditionKeywordOnOwnLine
    case noLineBreakAfterDeclarationEquals
    case noLineBreakAfterTypeAnnotationColon
    case functionTypeParametersOnePerLine
    case maximumFileLines
    case fileLengthPaths
    case defaultArgumentPaths
    case defaultArgumentAllowListFile
    case embeddedPaths
    case allowsForceUnwrapOfLiteralInitializers
    case maximumChainedTransforms
    case transformNames
    case britishSpellings
    case abbreviations
    case allowedNames
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let defaults = FlowkeyStyleConfiguration()
    func decoded<Value: Decodable>(_ key: CodingKeys, _ fallback: Value) throws -> Value {
      try container.decodeIfPresent(Value.self, forKey: key) ?? fallback
    }
    blankLineAfterMultilineStatements = try decoded(
      .blankLineAfterMultilineStatements,
      defaults.blankLineAfterMultilineStatements
    )
    blankLineBeforeDocumentationComments = try decoded(
      .blankLineBeforeDocumentationComments,
      defaults.blankLineBeforeDocumentationComments
    )
    switchCaseBlankLines = try decoded(.switchCaseBlankLines, defaults.switchCaseBlankLines)
    conditionKeywordOnOwnLine = try decoded(.conditionKeywordOnOwnLine, defaults.conditionKeywordOnOwnLine)
    noLineBreakAfterDeclarationEquals = try decoded(
      .noLineBreakAfterDeclarationEquals,
      defaults.noLineBreakAfterDeclarationEquals
    )
    noLineBreakAfterTypeAnnotationColon = try decoded(
      .noLineBreakAfterTypeAnnotationColon,
      defaults.noLineBreakAfterTypeAnnotationColon
    )
    functionTypeParametersOnePerLine = try decoded(
      .functionTypeParametersOnePerLine,
      defaults.functionTypeParametersOnePerLine
    )
    maximumFileLines = try decoded(.maximumFileLines, defaults.maximumFileLines)
    fileLengthPaths = try decoded(.fileLengthPaths, defaults.fileLengthPaths)
    defaultArgumentPaths = try decoded(.defaultArgumentPaths, defaults.defaultArgumentPaths)
    defaultArgumentAllowListFile = try decoded(
      .defaultArgumentAllowListFile,
      defaults.defaultArgumentAllowListFile
    )
    embeddedPaths = try decoded(.embeddedPaths, defaults.embeddedPaths)
    allowsForceUnwrapOfLiteralInitializers = try decoded(
      .allowsForceUnwrapOfLiteralInitializers,
      defaults.allowsForceUnwrapOfLiteralInitializers
    )
    maximumChainedTransforms = try decoded(.maximumChainedTransforms, defaults.maximumChainedTransforms)
    transformNames = try decoded(.transformNames, defaults.transformNames)
    britishSpellings = try decoded(.britishSpellings, defaults.britishSpellings)
    abbreviations = try decoded(.abbreviations, defaults.abbreviations)
    allowedNames = try decoded(.allowedNames, defaults.allowedNames)
  }

  /// Whether `fileURL` lies under one of `paths`, each a directory or file path relative to the
  /// repository root, such as `Sources/LogEvents`. An empty list holds every file.
  ///
  /// A file under the current directory, which is the repository root when swift-format runs there,
  /// matches a path that starts its path relative to that directory, so that `Sources` doesn't hold
  /// `Harness/Sources`. Any other file matches a path that appears in it as whole components.
  func contains(_ fileURL: URL, in paths: [String]) -> Bool {
    if paths.isEmpty {
      return true
    }
    let filePath = fileURL.standardizedFileURL.path
    let currentDirectory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).standardizedFileURL.path
    let rootPrefix = currentDirectory.hasSuffix("/") ? currentDirectory : currentDirectory + "/"
    for path in paths {
      let trimmedPath = path.hasSuffix("/") ? String(path.dropLast()) : path
      if filePath.hasPrefix(rootPrefix) {
        let relativePath = String(filePath.dropFirst(rootPrefix.count))
        if relativePath == trimmedPath || relativePath.hasPrefix(trimmedPath + "/") {
          return true
        }
      } else if filePath.hasSuffix("/" + trimmedPath) || filePath.contains("/" + trimmedPath + "/") {
        return true
      }
    }
    return false
  }
}
