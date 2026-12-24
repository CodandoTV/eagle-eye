import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:eagle_eye/analyzer/checker/exclusive_dependencies_rule_checker.dart';
import 'package:eagle_eye/analyzer/checker/forbidden_dependencies_rule_checker.dart';
import 'package:eagle_eye/analyzer/checker/instantiation_rule_checker.dart';
import 'package:eagle_eye/analyzer/import_uri_resolver.dart';
import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:eagle_eye/model/violation.dart';
import 'package:eagle_eye/util/check_reporter.dart';

/// A visitor that analyzes import and export directives to validate
/// architectural rules defined in an [EagleEyeConfigItem].
///
/// The [EagleEyeVisitor] traverses the Dart AST and checks each import and
/// export directive to ensure it follows the dependency rules specified in
/// [configItem]. It only validates **internal dependencies**: `package:` URIs
/// of the analyzed application and relative URIs that resolve into `lib/`,
/// both resolved through [ImportUriResolver]. External directives are skipped.
///
/// An export is a dependency: re-exporting a library is checked exactly like
/// importing it. Every URI of a conditional directive is checked too, so a
/// forbidden dependency cannot hide behind an `if (dart.library.io)`
/// configuration. `part` and `part of` directives are not dependency
/// directives and are intentionally out of scope.
///
/// Depending on the configuration, it can:
/// - Forbid any dependencies (`dependenciesAllowed: false`)
/// - Disallow specific dependencies (`forbiddenDependencies`)
/// - Restrict dependencies to specific modules only (`exclusiveDependencies`)
///
/// An empty dependency list constrains nothing and is treated exactly like an
/// omitted key, so the directive is allowed.
///
/// Violations are reported via the [errorCallback].
class EagleEyeVisitor extends RecursiveAstVisitor<void> {
  /// The configuration item that defines directive rules to enforce, if any.
  final EagleEyeConfigItem? configItem;

  /// Instantiation rules that apply to [filePath].
  final List<EagleEyeConfigItem> instantiationRules;

  /// The path of the file currently being analyzed.
  final String filePath;

  /// Callback used to report detected rule violations.
  final Function(Violation) errorCallback;

  /// Helper used for regex-based pattern matching.
  final RegexHelper regexHelper;

  /// The name of the current application, used to identify internal
  /// dependencies.
  final String applicationName;

  /// The parsed compilation unit, used to resolve line/column numbers.
  final CompilationUnit unit;

  /// Optional callback used to report each directive and pattern checked.
  final CheckReporter? onCheck;

  /// Creates a new [EagleEyeVisitor] with the given configuration,
  /// file path, callback, helpers, and optional [onCheck] reporter.
  EagleEyeVisitor({
    this.configItem,
    this.instantiationRules = const [],
    required this.filePath,
    required this.errorCallback,
    required this.regexHelper,
    required this.applicationName,
    required this.unit,
    this.onCheck,
  });

  late final ImportUriResolver _resolver = ImportUriResolver(
    applicationName: applicationName,
  );

  late final InstantiationRuleChecker _instantiationChecker =
      InstantiationRuleChecker(regexHelper, onCheck: onCheck);

  late final List<EagleEyeConfigItem> _activeInstantiationRules =
      instantiationRules.where((rule) {
        final allowedFiles = rule.instantiationAllowedFiles;
        if (allowedFiles == null || allowedFiles.isEmpty) {
          return false;
        }
        return !_instantiationChecker.isFileAllowed(
          filePath: filePath,
          allowedFilePatterns: allowedFiles,
        );
      }).toList();

  @override
  void visitImportDirective(ImportDirective node) {
    super.visitImportDirective(node);
    if (configItem != null) {
      _checkDirective(node, DirectiveKind.import);
    }
  }

  @override
  void visitExportDirective(ExportDirective node) {
    super.visitExportDirective(node);
    if (configItem != null) {
      _checkDirective(node, DirectiveKind.export);
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    super.visitInstanceCreationExpression(node);
    if (_activeInstantiationRules.isEmpty || node.isConst) {
      return;
    }

    final typeName = node.constructorName.type.name.lexeme;
    final constructorName = node.constructorName.name?.name;
    final target = constructorName == null
        ? typeName
        : '$typeName.$constructorName';

    _checkInstantiation(
      offset: node.offset,
      typeName: typeName,
      constructorTarget: target,
    );
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    if (_activeInstantiationRules.isEmpty) {
      return;
    }

    final targetNode = node.target;
    final String typeName;
    final String constructorTarget;

    if (targetNode == null) {
      final methodName = node.methodName.name;
      if (!_isPascalCase(methodName)) {
        return;
      }
      typeName = methodName;
      constructorTarget = methodName;
    } else if (targetNode is SimpleIdentifier) {
      final targetName = targetNode.name;
      if (!_isPascalCase(targetName)) {
        return;
      }
      typeName = targetName;
      constructorTarget = '$targetName.${node.methodName.name}';
    } else {
      return;
    }

    _checkInstantiation(
      offset: node.offset,
      typeName: typeName,
      constructorTarget: constructorTarget,
    );
  }

  bool _isPascalCase(String identifier) {
    if (identifier.isEmpty) {
      return false;
    }
    final firstCodeUnit = identifier.codeUnitAt(0);
    return firstCodeUnit >= 65 && firstCodeUnit <= 90;
  }

  void _checkInstantiation({
    required int offset,
    required String typeName,
    required String constructorTarget,
  }) {
    final location = unit.lineInfo.getLocation(offset);
    for (final rule in _activeInstantiationRules) {
      final errorDescription = _instantiationChecker.check(
        filePath: filePath,
        typeName: typeName,
        constructorTarget: constructorTarget,
        allowedInstantiations: rule.allowedInstantiations,
      );
      if (errorDescription != null) {
        errorCallback(
          Violation(
            ruleType: RuleType.disallowedInstantiation,
            filePath: filePath,
            lineNumber: location.lineNumber,
            columnNumber: location.columnNumber,
            expression: '$constructorTarget()',
            ruleName: rule.name,
            description: errorDescription,
          ),
        );
      }
    }
  }

  /// Checks the default URI of [node] and every URI declared by one of its
  /// `if (condition)` configurations.
  void _checkDirective(NamespaceDirective node, DirectiveKind kind) {
    final location = unit.lineInfo.getLocation(node.offset);
    final checkedUris = <String>{};

    _checkUri(
      uri: node.uri,
      kind: kind,
      lineNumber: location.lineNumber,
      columnNumber: location.columnNumber,
      checkedUris: checkedUris,
    );

    for (final configuration in node.configurations) {
      final configLocation = unit.lineInfo.getLocation(configuration.offset);
      _checkUri(
        uri: configuration.uri,
        kind: kind,
        lineNumber: configLocation.lineNumber,
        columnNumber: configLocation.columnNumber,
        condition: configuration.name.toSource(),
        checkedUris: checkedUris,
      );
    }
  }

  /// Resolves [uri] and checks it against the configured dependency rules.
  ///
  /// [checkedUris] remembers the URIs already evaluated for the current
  /// directive, so a URI repeated by several configurations is reported once.
  void _checkUri({
    required StringLiteral uri,
    required DirectiveKind kind,
    required int lineNumber,
    required int columnNumber,
    required Set<String> checkedUris,
    String? condition,
  }) {
    final conditionalSuffix = condition == null
        ? ''
        : ' conditional on $condition';
    final rawUri = uri.stringValue;

    if (rawUri == null) {
      onCheck?.call(
        '  skipping ${kind.name} without URI$conditionalSuffix '
        '(line $lineNumber)',
      );
      return;
    }
    if (!checkedUris.add(rawUri)) {
      return;
    }

    final resolved = _resolver.resolve(filePath: filePath, uri: rawUri);
    if (resolved == null) {
      onCheck?.call(
        '  skipping external ${kind.name} "$rawUri"$conditionalSuffix '
        '(line $lineNumber)',
      );
      return;
    }

    final resolvedSuffix = rawUri == resolved.packageUri
        ? ''
        : ' -> "${resolved.canonicalPath}"';
    onCheck?.call(
      '  internal ${kind.name} "$rawUri"$resolvedSuffix$conditionalSuffix '
      '(line $lineNumber)',
    );

    _checkResolvedDependency(
      rawUri: rawUri,
      resolved: resolved,
      kind: kind,
      lineNumber: lineNumber,
      columnNumber: columnNumber,
    );
  }

  /// Evaluates the configured rule for a resolved internal dependency and
  /// reports a [Violation] when it is broken.
  void _checkResolvedDependency({
    required String rawUri,
    required ResolvedImport resolved,
    required DirectiveKind kind,
    required int lineNumber,
    required int columnNumber,
  }) {
    final directiveConfig = configItem;
    if (directiveConfig == null) {
      return;
    }

    if (directiveConfig.forbidsAllImports) {
      onCheck?.call('    dependenciesAllowed is false -> violation');
      errorCallback(
        Violation(
          ruleType: RuleType.noImportsAllowed,
          directiveKind: kind,
          filePath: filePath,
          lineNumber: lineNumber,
          columnNumber: columnNumber,
          importUri: rawUri,
          ruleName: directiveConfig.name,
          description: '$filePath should not contains any ${kind.name}.',
        ),
      );
      return;
    }

    if (directiveConfig.hasForbiddenDependencies) {
      onCheck?.call('    rule type: forbiddenDependencies');
      final checker = ForbiddenDependenciesRuleChecker(
        regexHelper,
        onCheck: onCheck,
      );
      final errorDescription = checker.check(
        noDepsWithPatterns: directiveConfig.forbiddenDependencies!,
        dependency: resolved.canonicalPath,
        packageUri: resolved.packageUri,
        filePath: filePath,
      );

      if (errorDescription != null) {
        errorCallback(
          Violation(
            ruleType: RuleType.forbiddenDependency,
            directiveKind: kind,
            filePath: filePath,
            lineNumber: lineNumber,
            columnNumber: columnNumber,
            importUri: rawUri,
            ruleName: directiveConfig.name,
            description: errorDescription,
          ),
        );
      }
      return;
    }

    if (directiveConfig.hasExclusiveDependencies) {
      onCheck?.call('    rule type: exclusiveDependencies');
      final checker = ExclusiveDependenciesRuleChecker(
        regexHelper,
        onCheck: onCheck,
      );
      final errorDescription = checker.check(
        justWithPatterns: directiveConfig.exclusiveDependencies!,
        dependency: resolved.canonicalPath,
        packageUri: resolved.packageUri,
        filePath: filePath,
      );

      if (errorDescription != null) {
        errorCallback(
          Violation(
            ruleType: RuleType.exclusiveDependency,
            directiveKind: kind,
            filePath: filePath,
            lineNumber: lineNumber,
            columnNumber: columnNumber,
            importUri: rawUri,
            ruleName: directiveConfig.name,
            description: errorDescription,
          ),
        );
      }
      return;
    }

    onCheck?.call('    no dependency constraint configured -> allowed');
  }
}
