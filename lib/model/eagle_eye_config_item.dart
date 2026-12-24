/// Represents a single rule item in the Eagle Eye configuration file.
///
/// Each [EagleEyeConfigItem] defines dependency constraints for files
/// that match a specific [filePattern].
/// These constraints control which imports are allowed or forbidden
/// within that scope.
///
/// Configuration behavior:
/// - If [dependenciesAllowed] is `false`, the file cannot import anything.
/// - If [forbiddenDependencies] lists at least one pattern, the file **cannot**
///   import any module matching those patterns.
/// - If [exclusiveDependencies] lists at least one pattern, the file **can
///   only** import modules that match those patterns.
///
/// - If [instantiationAllowedFiles] lists at least one pattern, non-`const`
///   instance creation is forbidden outside files matching those patterns
///   (except types/constructors matching [allowedInstantiations]).
///
/// An empty dependency list constrains nothing: it behaves exactly like an
/// omitted key. Use [forbidsAllImports] and the `has*` getters to read the
/// effective constraint instead of inspecting the raw lists.
class EagleEyeConfigItem {
  /// If `false`, the file should not contain any import statements.
  bool? dependenciesAllowed = true;

  /// List of regex or wildcard patterns representing forbidden imports.
  List<String>? forbiddenDependencies;

  /// List of regex or wildcard patterns representing allowed imports.
  List<String>? exclusiveDependencies;

  /// List of file patterns where instance creation is permitted.
  List<String>? instantiationAllowedFiles;

  /// List of type or constructor patterns always allowed to be instantiated.
  List<String>? allowedInstantiations;

  /// Pattern used to identify which files this rule applies to.
  ///
  /// Optional when [instantiationAllowedFiles] is configured, in which case
  /// the instantiation rule applies globally.
  String? filePattern;

  /// Optional human-readable name for this rule.
  String? name;

  /// Creates a new [EagleEyeConfigItem] instance with the given parameters.
  EagleEyeConfigItem({
    this.dependenciesAllowed,
    this.forbiddenDependencies,
    this.exclusiveDependencies,
    this.instantiationAllowedFiles,
    this.allowedInstantiations,
    this.filePattern,
    this.name,
  });

  /// Whether this rule forbids every internal import.
  ///
  /// Only an explicit `false` in [dependenciesAllowed] forbids imports; an
  /// omitted value (or `true`) does not.
  bool get forbidsAllImports => dependenciesAllowed == false;

  /// Whether [forbiddenDependencies] lists at least one pattern to enforce.
  ///
  /// An empty list is ignored: it constrains nothing, exactly like omitting
  /// the key.
  bool get hasForbiddenDependencies =>
      forbiddenDependencies?.isNotEmpty ?? false;

  /// Whether [exclusiveDependencies] lists at least one pattern to enforce.
  ///
  /// An empty list is ignored: it constrains nothing, exactly like omitting
  /// the key.
  bool get hasExclusiveDependencies =>
      exclusiveDependencies?.isNotEmpty ?? false;

  /// Whether [instantiationAllowedFiles] lists at least one pattern to enforce.
  ///
  /// An empty list is ignored: it constrains nothing, exactly like omitting
  /// the key.
  bool get hasInstantiationAllowedFiles =>
      instantiationAllowedFiles?.isNotEmpty ?? false;

  /// Whether [allowedInstantiations] lists at least one pattern.
  bool get hasAllowedInstantiations =>
      allowedInstantiations?.isNotEmpty ?? false;
}
