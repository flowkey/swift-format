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
import SwiftSyntax

/// Parameters have no default values; every call passes each argument.
///
/// A declaration whose defaults are essential to its API's clarity is listed in the file named by
/// `flowkeyStyle.defaultArgumentAllowListFile`, one per line as `path declaration`, the declaration
/// being `init`, `subscript` or `func name` (the format of apollo-swift's
/// `scripts/default-arguments.txt`). An entry whose declaration no longer has defaults is reported,
/// so the list only shrinks. Only files under `flowkeyStyle.defaultArgumentPaths` are checked.
///
/// Lint: A declaration with a default argument value that the allow-list doesn't name, or an
/// allow-list entry without defaults, yields a lint error.
@_spi(Rules)
public final class NoDefaultArgumentValues: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  public override func visit(_ node: SourceFileSyntax) -> SyntaxVisitorContinueKind {
    let style = context.configuration.flowkeyStyle
    guard style.contains(context.fileURL, in: style.defaultArgumentPaths) else {
      return .skipChildren
    }
    var allowedDeclarations: Set<String> = []
    if let listPath = style.defaultArgumentAllowListFile {
      guard let list = try? String(contentsOfFile: listPath, encoding: .utf8) else {
        diagnose(.unreadableAllowList(listPath), on: node)
        return .skipChildren
      }
      for line in list.split(separator: "\n") {
        guard let separator = line.firstIndex(of: " ") else {
          continue
        }
        let path = String(line[..<separator])
        if context.fileURL.standardizedFileURL.path == path || context.fileURL.standardizedFileURL.path.hasSuffix("/" + path) {
          allowedDeclarations.insert(line[line.index(after: separator)...].trimmingCharacters(in: .whitespaces))
        }
      }
    }

    let collector = DefaultValueCollector(viewMode: .sourceAccurate)
    collector.walk(node)
    for (declaration, defaultValue) in collector.defaultValues where !allowedDeclarations.contains(declaration) {
      diagnose(.passArgumentInstead(declaration), on: defaultValue)
    }
    let declarationsWithDefaults = Set(collector.defaultValues.map(\.declaration))
    for declaration in allowedDeclarations.subtracting(declarationsWithDefaults).sorted() {
      diagnose(.staleAllowListEntry(declaration), on: node)
    }
    return .skipChildren
  }
}

/// Collects each default argument value with the name of its declaration: `init`, `subscript` or
/// `func name`, as check.sh's `defaults` step names them.
private final class DefaultValueCollector: SyntaxVisitor {
  var defaultValues: [(declaration: String, defaultValue: InitializerClauseSyntax)] = []

  override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
    collect(node.signature.parameterClause, declaration: "func \(node.name.text)")
    return .visitChildren
  }

  override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
    collect(node.signature.parameterClause, declaration: "init" + (node.optionalMark?.text ?? ""))
    return .visitChildren
  }

  override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
    collect(node.parameterClause, declaration: "subscript")
    return .visitChildren
  }

  private func collect(_ parameters: FunctionParameterClauseSyntax, declaration: String) {
    for parameter in parameters.parameters {
      if let defaultValue = parameter.defaultValue {
        defaultValues.append((declaration, defaultValue))
      }
    }
  }
}

extension Finding.Message {
  fileprivate static func passArgumentInstead(_ declaration: String) -> Finding.Message {
    "'\(declaration)' has a default argument value; pass the argument at every call (swift-style: Calls)"
  }

  fileprivate static func staleAllowListEntry(_ declaration: String) -> Finding.Message {
    "'\(declaration)' is allow-listed for default argument values but has none; remove it from the allow-list"
  }

  fileprivate static func unreadableAllowList(_ path: String) -> Finding.Message {
    "cannot read the default argument allow-list '\(path)'"
  }
}
