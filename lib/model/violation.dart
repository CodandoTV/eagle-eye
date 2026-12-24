/// Identifies the type of architectural rule that was violated.
enum RuleType {
  /// The file must contain no imports at all.
  noImportsAllowed,

  /// The file imported a dependency that is forbidden.
  forbiddenDependency,

  /// The file imported a dependency outside the exclusive allowlist.
  exclusiveDependency,

  /// The file instantiated a class outside allowed composition-root files.
  disallowedInstantiation,
}

/// The kind of directive that introduced a dependency.
///
/// An `export` re-exports a library exactly like importing it, so both kinds
/// are checked by the same dependency rules. The names double as the keyword
/// the violation renders: `import` or `export`.
enum DirectiveKind {
  /// A dependency declared by an `import` directive.
  import,

  /// A dependency declared by an `export` directive.
  export,
}

/// Represents a single architecture violation detected during analysis.
class Violation {
  /// Which rule type was violated.
  final RuleType ruleType;

  /// The kind of directive that declared the offending dependency.
  final DirectiveKind directiveKind;

  /// Path of the file containing the violation.
  final String filePath;

  /// Line number (1-based) where the violation occurred.
  final int lineNumber;

  /// Column number (1-based) where the violation occurred.
  final int columnNumber;

  /// The import or export URI that triggered the violation, if applicable.
  final String? importUri;

  /// The instantiation expression that triggered the violation, if applicable.
  final String? expression;

  /// Optional human-readable name from the config rule.
  final String? ruleName;

  /// Human-readable description of the violation.
  final String description;

  /// Creates a new [Violation] with the given properties.
  const Violation({
    required this.ruleType,
    required this.filePath,
    required this.lineNumber,
    required this.columnNumber,
    this.directiveKind = DirectiveKind.import,
    this.importUri,
    this.expression,
    this.ruleName,
    required this.description,
  });
}
