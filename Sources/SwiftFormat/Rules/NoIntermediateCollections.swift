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


import SwiftSyntax

/// An eager transform that builds a collection (`map`, `filter`, `sorted`, …) is not read through
/// a further member access in the same chain, because that builds a throwaway collection.
///
/// `songs.filter { $0.isValid }.count` copies the matching songs only to count them; `.lazy`, or a
/// single pass such as `count(where:)`, `first(where:)` or `reduce(into:)`, does the same work
/// without the copy. Transforms may otherwise chain freely: a chain after `.lazy` is accepted, and
/// so is a transform whose result is returned, assigned, passed as an argument or iterated. A
/// receiver declared in reach (a parameter, a local or a property of an enclosing type in the same
/// file) as lazy (initialized from a `.lazy` chain, typed `Lazy…`, `some Sequence` or
/// `some Collection`) is accepted too.
///
/// `map` and `flatMap` also belong to `Optional` and `Result`, which never build a collection. Without
/// a type checker, the rule takes them to be `Optional`'s or `Result`'s when the receiver is declared
/// optional, is reached through `?.`, ends in `.first`, `.last`, `min()`, `max()`, `popFirst()`,
/// `popLast()`, `first(where:)`, `last(where:)`, `min(by:)`, `max(by:)` or a subscript, or is a call
/// of a type other than a collection type (`LessonSlideID(id)`, `Result { … }`); when `flatMap`'s
/// closure returns such a type; when the result is read through `?.`, `.mapError`, `.flatMapError`
/// or `.get()`, is the left operand of `??`, is returned as or assigned to an optional of a non-array
/// type, or is assigned to a local later read through `?.` or `??`. A `map` or `flatMap` taken to be
/// `Optional`'s or `Result`'s carries that over to the `map` or `flatMap` it is chained to. The method
/// names that count as transforms are set in `flowkeyStyle`.
///
/// Lint: A transform whose result is the base of a further member access yields a lint error.
@_spi(Rules)
public final class NoIntermediateCollections: SyntaxLintRule {
  public override class var isOptIn: Bool { return true }

  /// How many declarations the rule follows from a receiver to the initializer it was declared with.
  private static let declarationDepthLimit = 4

  public override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
    guard
      let transform = node.calledExpression.as(MemberAccessExprSyntax.self),
      context.configuration.flowkeyStyle.intermediateCollectionTransforms.contains(transform.declName.baseName.text),
      let consumer = node.parent?.as(MemberAccessExprSyntax.self),
      consumer.base.map(Syntax.init) == Syntax(node),
      !isLazy(transform.base, depth: 0),
      !isOptionalOrResultTransform(node, consumer: consumer)
    else {
      return .visitChildren
    }
    diagnose(
      .intermediateCollection(
        transform: transform.declName.baseName.text,
        consumer: consumer.declName.baseName.text
      ),
      on: transform.declName
    )
    return .visitChildren
  }

  // MARK: - Lazy receivers

  /// Whether `.lazy` appears earlier in the chain that ends in `expression`, or the chain starts at a
  /// name declared lazy.
  private func isLazy(_ expression: ExprSyntax?, depth: Int) -> Bool {
    var link = expression
    while let current = link {
      if let memberAccess = current.as(MemberAccessExprSyntax.self) {
        if memberAccess.declName.baseName.text == "lazy" {
          return true
        }
        if let declaration = declaration(ofReference: current, depth: depth) {
          return isLazy(declaration, depth: depth + 1)
        }
        link = memberAccess.base
      } else if let call = current.as(FunctionCallExprSyntax.self) {
        link = call.calledExpression
      } else if let optionalChaining = current.as(OptionalChainingExprSyntax.self) {
        link = optionalChaining.expression
      } else if let forceUnwrap = current.as(ForceUnwrapExprSyntax.self) {
        link = forceUnwrap.expression
      } else if let declaration = declaration(ofReference: current, depth: depth) {
        return isLazy(declaration, depth: depth + 1)
      } else {
        return false
      }
    }
    return false
  }

  private func isLazy(_ declaration: Declaration, depth: Int) -> Bool {
    if let type = declaration.type {
      if let someOrAny = type.as(SomeOrAnyTypeSyntax.self) {
        let constraint = someOrAny.constraint.trimmedDescription
        return constraint == "Sequence" || constraint.hasPrefix("Sequence<")
          || constraint == "Collection" || constraint.hasPrefix("Collection<")
      }
      return typeName(type)?.hasPrefix("Lazy") ?? false
    }
    return isLazy(declaration.initializer, depth: depth)
  }

  // MARK: - Optional and Result transforms

  /// Whether `call`, a transform read through `consumer`, is `Optional`'s or `Result`'s rather than a
  /// collection's.
  private func isOptionalOrResultTransform(_ call: FunctionCallExprSyntax, consumer: MemberAccessExprSyntax) -> Bool {
    if Self.resultOnlyMembers.contains(consumer.declName.baseName.text) {
      return true
    }
    guard isWrapperTransform(call) else {
      return false
    }
    if isWrapped(call.calledExpression.as(MemberAccessExprSyntax.self)?.base, depth: 0)
      || returnsNonCollection(flatMap: call)
    {
      return true
    }
    guard
      let consumerCall = consumer.parent?.as(FunctionCallExprSyntax.self),
      consumerCall.calledExpression.id == consumer.id,
      isWrapperTransform(consumerCall)
    else {
      return false
    }
    return hasWrappedResult(consumerCall)
  }

  /// Members only `Result` has, so a transform read through one is `Result`'s.
  private static let resultOnlyMembers: Set<String> = ["mapError", "flatMapError", "get"]

  /// Whether `call` is a `map` or `flatMap`, the transforms `Optional` and `Result` share with collections.
  private func isWrapperTransform(_ call: FunctionCallExprSyntax) -> Bool {
    guard let memberAccess = call.calledExpression.as(MemberAccessExprSyntax.self) else {
      return false
    }
    let name = memberAccess.declName.baseName.text
    return name == "map" || name == "flatMap"
  }

  /// Whether `call` is a `flatMap` whose closure returns a call of a non-collection type, which only
  /// `Optional.flatMap` and `Result.flatMap` accept without deprecation.
  private func returnsNonCollection(flatMap call: FunctionCallExprSyntax) -> Bool {
    guard
      call.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text == "flatMap",
      let closure = call.trailingClosure ?? call.arguments.first?.expression.as(ClosureExprSyntax.self),
      closure.statements.count == 1,
      let body = closure.statements.first?.item.as(ExprSyntax.self),
      let bodyCall = body.as(FunctionCallExprSyntax.self)
    else {
      return false
    }
    return isNonCollectionInitializer(bodyCall)
  }

  /// Whether `expression` is an `Optional` or a `Result`, never a collection.
  private func isWrapped(_ expression: ExprSyntax?, depth: Int) -> Bool {
    guard let expression, depth <= Self.declarationDepthLimit else {
      return false
    }
    if hasOptionalChaining(expression) || expression.is(SubscriptCallExprSyntax.self) {
      return true
    }
    if let memberAccess = expression.as(MemberAccessExprSyntax.self),
      Self.optionalProperties.contains(memberAccess.declName.baseName.text)
    {
      return true
    }
    if let call = expression.as(FunctionCallExprSyntax.self) {
      return isWrapped(call: call, depth: depth)
    }
    guard let declaration = declaration(ofReference: expression, depth: depth) else {
      return false
    }
    if let type = declaration.type {
      return isOptional(type)
    }
    return isWrapped(declaration.initializer, depth: depth + 1)
  }

  /// Properties of a collection that are an optional element.
  private static let optionalProperties: Set<String> = ["first", "last"]

  private func isWrapped(call: FunctionCallExprSyntax, depth: Int) -> Bool {
    guard let memberAccess = call.calledExpression.as(MemberAccessExprSyntax.self) else {
      return isNonCollectionInitializer(call)
    }
    let name = memberAccess.declName.baseName.text
    let hasClosure = call.trailingClosure != nil
    let labels = call.arguments.map { $0.label?.text }
    switch name {
    case "min", "max":
      return labels.isEmpty && !hasClosure || labels == ["by"] || labels.isEmpty && hasClosure
    case "popFirst", "popLast":
      return labels.isEmpty && !hasClosure
    case "first", "last":
      return labels == ["where"] || labels.isEmpty && hasClosure
    case "map", "flatMap":
      return returnsNonCollection(flatMap: call) || isWrapped(memberAccess.base, depth: depth)
    default:
      return isNonCollectionInitializer(call)
    }
  }

  /// Whether `call` calls the initializer of a type (an UpperCamelCase name) other than a collection type.
  private func isNonCollectionInitializer(_ call: FunctionCallExprSyntax) -> Bool {
    var called = call.calledExpression
    if let specialization = called.as(GenericSpecializationExprSyntax.self) {
      called = specialization.expression
    }
    let name: String
    if let reference = called.as(DeclReferenceExprSyntax.self) {
      name = reference.baseName.text
    } else if let memberAccess = called.as(MemberAccessExprSyntax.self), memberAccess.base != nil {
      name = memberAccess.declName.baseName.text
    } else {
      return false
    }
    guard let firstCharacter = name.first, firstCharacter.isUppercase else {
      return false
    }
    return !Self.collectionTypeNames.contains(name) && !name.hasSuffix("Array") && !name.hasSuffix("Set")
  }

  /// Collection types whose initializers are not taken to be `Optional` or `Result`.
  private static let collectionTypeNames: Set<String> = [
    "Array", "ContiguousArray", "Set", "Dictionary", "String", "Substring", "Data",
  ]

  /// Whether `?.` appears in the chain that ends in `expression`.
  private func hasOptionalChaining(_ expression: ExprSyntax) -> Bool {
    var link: ExprSyntax? = expression
    while let current = link {
      if current.is(OptionalChainingExprSyntax.self) {
        return true
      } else if let memberAccess = current.as(MemberAccessExprSyntax.self) {
        link = memberAccess.base
      } else if let call = current.as(FunctionCallExprSyntax.self) {
        link = call.calledExpression
      } else if let subscriptCall = current.as(SubscriptCallExprSyntax.self) {
        link = subscriptCall.calledExpression
      } else if let forceUnwrap = current.as(ForceUnwrapExprSyntax.self) {
        link = forceUnwrap.expression
      } else {
        return false
      }
    }
    return false
  }

  /// Whether the value of `call`, a `map` or `flatMap`, is shown by its use to be an `Optional` or a
  /// `Result`.
  private func hasWrappedResult(_ call: FunctionCallExprSyntax) -> Bool {
    guard let parent = call.parent else {
      return false
    }
    if parent.is(OptionalChainingExprSyntax.self) {
      return true
    }
    if let memberAccess = parent.as(MemberAccessExprSyntax.self), memberAccess.base?.id == call.id {
      if Self.resultOnlyMembers.contains(memberAccess.declName.baseName.text) {
        return true
      }
      guard
        let nextCall = memberAccess.parent?.as(FunctionCallExprSyntax.self),
        nextCall.calledExpression.id == memberAccess.id,
        isWrapperTransform(nextCall)
      else {
        return false
      }
      return hasWrappedResult(nextCall)
    }
    if let infix = parent.as(InfixOperatorExprSyntax.self) {
      return infix.leftOperand.id == call.id && infix.operator.as(BinaryOperatorExprSyntax.self)?.operator.text == "??"
    }
    if let initializer = parent.as(InitializerClauseSyntax.self),
      let binding = initializer.parent?.as(PatternBindingSyntax.self)
    {
      if let type = binding.typeAnnotation?.type {
        return isOptionalOfNonArray(type)
      }
      guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else {
        return false
      }
      return isReadAsOptional(name, after: Syntax(binding))
    }
    if let returnType = returnTypeIfReturned(Syntax(call)) {
      return isOptionalOfNonArray(returnType)
    }
    return false
  }

  /// The declared type of the function, closure or computed property that returns `node`, when
  /// `node` is a returned expression.
  private func returnTypeIfReturned(_ node: Syntax) -> TypeSyntax? {
    guard let parent = node.parent else {
      return nil
    }
    if !parent.is(ReturnStmtSyntax.self) {
      guard
        let item = parent.as(CodeBlockItemSyntax.self),
        let list = item.parent?.as(CodeBlockItemListSyntax.self),
        list.count == 1,
        let body = list.parent,
        body.is(ClosureExprSyntax.self) || body.is(AccessorBlockSyntax.self)
          || body.parent?.is(FunctionDeclSyntax.self) == true || body.parent?.is(AccessorDeclSyntax.self) == true
      else {
        return nil
      }
    }
    var ancestor = parent.parent
    while let current = ancestor {
      if let function = current.as(FunctionDeclSyntax.self) {
        return function.signature.returnClause?.type
      }
      if let closure = current.as(ClosureExprSyntax.self) {
        return closure.signature?.returnClause?.type
      }
      if let subscriptDecl = current.as(SubscriptDeclSyntax.self) {
        return subscriptDecl.returnClause.type
      }
      if let binding = current.as(PatternBindingSyntax.self) {
        return binding.typeAnnotation?.type
      }
      if current.is(InitializerDeclSyntax.self) || current.is(DeinitializerDeclSyntax.self) {
        return nil
      }
      ancestor = current.parent
    }
    return nil
  }

  /// Whether `name`, declared by `declaration`, is read through `?.` or as the left operand of `??` in
  /// a later statement of the same block.
  private func isReadAsOptional(_ name: String, after declaration: Syntax) -> Bool {
    var ancestor = declaration.parent
    while let current = ancestor, !current.is(CodeBlockItemSyntax.self) {
      ancestor = current.parent
    }
    guard
      let item = ancestor?.as(CodeBlockItemSyntax.self),
      let list = item.parent?.as(CodeBlockItemListSyntax.self),
      let itemIndex = list.firstIndex(where: { $0.id == item.id })
    else {
      return false
    }
    let finder = OptionalReadFinder(name: name)
    for laterItem in list[list.index(after: itemIndex)...] {
      finder.walk(laterItem)
      if finder.isFound {
        return true
      }
    }
    return false
  }

  // MARK: - Types

  private func isOptional(_ type: TypeSyntax) -> Bool {
    type.is(OptionalTypeSyntax.self) || type.is(ImplicitlyUnwrappedOptionalTypeSyntax.self)
      || type.as(IdentifierTypeSyntax.self)?.name.text == "Optional"
  }

  /// Whether `type` is an optional that `Sequence.map`'s array cannot be.
  private func isOptionalOfNonArray(_ type: TypeSyntax) -> Bool {
    let wrapped: TypeSyntax?
    if let optional = type.as(OptionalTypeSyntax.self) {
      wrapped = optional.wrappedType
    } else if let implicitlyUnwrapped = type.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
      wrapped = implicitlyUnwrapped.wrappedType
    } else if let identifier = type.as(IdentifierTypeSyntax.self), identifier.name.text == "Optional" {
      wrapped = identifier.genericArgumentClause?.arguments.first?.argument.as(TypeSyntax.self)
    } else {
      return false
    }
    guard let wrapped else {
      return false
    }
    let name = typeName(wrapped)
    return !wrapped.is(ArrayTypeSyntax.self) && name != "Array" && name != "ContiguousArray"
  }

  private func typeName(_ type: TypeSyntax) -> String? {
    if let identifier = type.as(IdentifierTypeSyntax.self) {
      return identifier.name.text
    }
    return type.as(MemberTypeSyntax.self)?.name.text
  }

  // MARK: - Declarations

  /// What the rule can read of a name's declaration: its written type, else its initializer.
  private struct Declaration {
    var type: TypeSyntax?
    var initializer: ExprSyntax?
  }

  /// The declaration of `expression` when it is a plain name or `self.name` declared in reach.
  private func declaration(ofReference expression: ExprSyntax, depth: Int) -> Declaration? {
    guard depth <= Self.declarationDepthLimit else {
      return nil
    }
    if let reference = expression.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
      return declaration(of: reference.baseName.text, from: Syntax(reference), membersOnly: false)
    }
    if let memberAccess = expression.as(MemberAccessExprSyntax.self),
      memberAccess.base?.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.self)
    {
      return declaration(of: memberAccess.declName.baseName.text, from: Syntax(memberAccess), membersOnly: true)
    }
    return nil
  }

  /// The innermost declaration of `name` in the scopes enclosing `node`: closure and function
  /// parameters, optional bindings, earlier statements of enclosing blocks, and properties of
  /// enclosing types. A binding the rule cannot read (a `for` pattern, `if let`) yields an empty
  /// declaration, so that it hides outer ones.
  private func declaration(of name: String, from node: Syntax, membersOnly: Bool) -> Declaration? {
    var child = node
    var ancestor = node.parent
    while let current = ancestor {
      defer {
        child = current
        ancestor = current.parent
      }
      if let memberBlock = current.as(MemberBlockSyntax.self) {
        if let found = memberDeclaration(of: name, in: memberBlock) {
          return found
        }
        continue
      }
      if membersOnly {
        continue
      }
      if let list = current.as(CodeBlockItemListSyntax.self) {
        if let found = blockDeclaration(of: name, in: list, before: child) {
          return found
        }
      } else if let closure = current.as(ClosureExprSyntax.self) {
        if let found = closureParameter(name, of: closure) {
          return found
        }
      } else if let parameters = functionParameters(of: current) {
        for parameter in parameters where (parameter.secondName ?? parameter.firstName).text == name {
          return Declaration(type: parameter.type)
        }
      } else if let forStatement = current.as(ForStmtSyntax.self), child.id == forStatement.body.id {
        if binds(name, forStatement.pattern) {
          return Declaration()
        }
      } else if let conditions = conditions(of: current, body: child), bindsOptionally(name, conditions) {
        return Declaration()
      }
    }
    return nil
  }

  private func memberDeclaration(of name: String, in memberBlock: MemberBlockSyntax) -> Declaration? {
    for member in memberBlock.members {
      guard let variable = member.decl.as(VariableDeclSyntax.self) else {
        continue
      }
      if let found = bindingDeclaration(of: name, in: variable) {
        return found
      }
    }
    return nil
  }

  private func blockDeclaration(of name: String, in list: CodeBlockItemListSyntax, before child: Syntax) -> Declaration? {
    var found: Declaration?
    for item in list {
      if item.id == child.id {
        break
      }
      if let variable = item.item.as(VariableDeclSyntax.self), let binding = bindingDeclaration(of: name, in: variable) {
        found = binding
      } else if let guardStatement = item.item.as(GuardStmtSyntax.self), bindsOptionally(name, guardStatement.conditions) {
        found = Declaration()
      }
    }
    return found
  }

  private func bindingDeclaration(of name: String, in variable: VariableDeclSyntax) -> Declaration? {
    for binding in variable.bindings {
      guard binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == name else {
        continue
      }
      return Declaration(type: binding.typeAnnotation?.type, initializer: binding.initializer?.value)
    }
    return nil
  }

  private func closureParameter(_ name: String, of closure: ClosureExprSyntax) -> Declaration? {
    switch closure.signature?.parameterClause {
    case .simpleInput(let parameters):
      for parameter in parameters where parameter.name.text == name {
        return Declaration()
      }
    case .parameterClause(let clause):
      for parameter in clause.parameters where (parameter.secondName ?? parameter.firstName).text == name {
        return Declaration(type: parameter.type)
      }
    case nil:
      break
    }
    return nil
  }

  private func functionParameters(of node: Syntax) -> FunctionParameterListSyntax? {
    if let function = node.as(FunctionDeclSyntax.self) {
      return function.signature.parameterClause.parameters
    }
    if let initializer = node.as(InitializerDeclSyntax.self) {
      return initializer.signature.parameterClause.parameters
    }
    if let subscriptDecl = node.as(SubscriptDeclSyntax.self) {
      return subscriptDecl.parameterClause.parameters
    }
    return nil
  }

  /// The conditions of the `if` or `while` whose body is `body`.
  private func conditions(of node: Syntax, body: Syntax) -> ConditionElementListSyntax? {
    if let ifExpression = node.as(IfExprSyntax.self), body.id == ifExpression.body.id {
      return ifExpression.conditions
    }
    if let whileStatement = node.as(WhileStmtSyntax.self), body.id == whileStatement.body.id {
      return whileStatement.conditions
    }
    return nil
  }

  private func bindsOptionally(_ name: String, _ conditions: ConditionElementListSyntax) -> Bool {
    conditions.contains { condition in
      guard let binding = condition.condition.as(OptionalBindingConditionSyntax.self) else {
        return false
      }
      return binds(name, binding.pattern)
    }
  }

  private func binds(_ name: String, _ pattern: PatternSyntax) -> Bool {
    pattern.tokens(viewMode: .sourceAccurate).contains { $0.tokenKind == .identifier(name) }
  }
}

/// Finds `name?` or `name ?? …`.
private final class OptionalReadFinder: SyntaxVisitor {
  let name: String
  var isFound = false

  init(name: String) {
    self.name = name
    super.init(viewMode: .sourceAccurate)
  }

  override func visit(_ node: OptionalChainingExprSyntax) -> SyntaxVisitorContinueKind {
    if node.expression.as(DeclReferenceExprSyntax.self)?.baseName.text == name {
      isFound = true
    }
    return isFound ? .skipChildren : .visitChildren
  }

  override func visit(_ node: InfixOperatorExprSyntax) -> SyntaxVisitorContinueKind {
    if node.operator.as(BinaryOperatorExprSyntax.self)?.operator.text == "??",
      node.leftOperand.as(DeclReferenceExprSyntax.self)?.baseName.text == name
    {
      isFound = true
    }
    return isFound ? .skipChildren : .visitChildren
  }
}

extension Finding.Message {
  fileprivate static func intermediateCollection(transform: String, consumer: String) -> Finding.Message {
    let collection = transform.hasSuffix("Values") ? "a dictionary" : "an array"
    return """
      `\(transform)` builds \(collection) that `.\(consumer)` only reads; use `.lazy` or a single pass such as \
      `first(where:)` / `count(where:)` / `reduce(into:)` (swift-style: Values over mutation)
      """
  }
}
