import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/util/check_reporter.dart';

/// Validates whether a file is allowed to instantiate classes directly.
///
/// Files matching any pattern in `instantiationAllowedFiles` are exempt (for
/// example, composition roots like `dependency_injection.dart`). In all other
/// files, instantiations are allowed only when the class name or constructor
/// target matches a pattern in `allowedInstantiations`.
class InstantiationRuleChecker {
  /// Helper used for regex-based pattern matching.
  final RegexHelper regexHelper;

  /// Optional callback used to report each pattern checked.
  final CheckReporter? onCheck;

  /// Creates a new [InstantiationRuleChecker] with the given [regexHelper]
  /// and optional [onCheck] reporter.
  InstantiationRuleChecker(this.regexHelper, {this.onCheck});

  /// Returns `true` when [filePath] matches at least one pattern in
  /// [allowedFilePatterns].
  bool isFileAllowed({
    required String filePath,
    required List<String> allowedFilePatterns,
  }) {
    for (final pattern in allowedFilePatterns) {
      final matches = regexHelper.matchesPattern(filePath, pattern);
      onCheck?.call(
        '    instantiationAllowedFiles "$pattern" vs "$filePath": '
        '${matches ? 'allowed' : 'no match'}',
      );
      if (matches) {
        return true;
      }
    }
    return false;
  }

  /// Checks whether instantiating [typeName] / [constructorTarget] in
  /// [filePath] is permitted by [allowedInstantiations].
  ///
  /// Returns `null` when allowed, or a human-readable violation description
  /// when disallowed.
  String? check({
    required String filePath,
    required String typeName,
    required String constructorTarget,
    List<String>? allowedInstantiations,
  }) {
    final allowlist = allowedInstantiations ?? const <String>[];
    final candidates = typeName == constructorTarget
        ? <String>[typeName]
        : <String>[typeName, constructorTarget];

    for (final pattern in allowlist) {
      final matches = candidates.any(
        (candidate) => regexHelper.matchesPattern(candidate, pattern),
      );
      onCheck?.call(
        '    allowedInstantiations "$pattern" vs "$constructorTarget": '
        '${matches ? 'allowed' : 'no match'}',
      );
      if (matches) {
        return null;
      }
    }

    return '$filePath should not instantiate $constructorTarget';
  }
}
