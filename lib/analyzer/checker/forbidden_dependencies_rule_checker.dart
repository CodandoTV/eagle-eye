import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/util/check_reporter.dart';

/// Validates whether a file imports disallowed dependencies.
///
/// Tests each import against a list of forbidden dependency patterns.
/// Returns a description string if a violation is found.
class ForbiddenDependenciesRuleChecker {
  /// Helper used for regex-based pattern matching.
  RegexHelper regexHelper;

  /// Optional callback used to report each pattern checked.
  final CheckReporter? onCheck;

  /// Creates a new [ForbiddenDependenciesRuleChecker] with the given
  /// [regexHelper] and optional [onCheck] reporter.
  ForbiddenDependenciesRuleChecker(this.regexHelper, {this.onCheck});

  /// Checks if [dependency] violates any of [noDepsWithPatterns]
  /// for the given [filePath].
  ///
  /// [dependency] is EagleEye's canonical internal form (for example
  /// `lib/data/repo.dart`). [packageUri] is the equivalent
  /// `package:<app>/...` form, so patterns written in either style match the
  /// same dependency.
  ///
  /// Returns a violation description if a pattern matches, or `null`
  /// if all checks pass.
  String? check({
    required List<String> noDepsWithPatterns,
    required String dependency,
    String? packageUri,
    required String filePath,
  }) {
    final dependencies = packageUri == null
        ? <String>[dependency]
        : <String>[dependency, packageUri];
    for (var noDepsWithItem in noDepsWithPatterns) {
      var matches = dependencies.any(
        (form) => regexHelper.matchesPattern(form, noDepsWithItem),
      );
      onCheck?.call(
        '    forbidden pattern "$noDepsWithItem": '
        '${matches ? 'match -> violation' : 'no match'}',
      );
      if (matches == true) {
        return '$filePath should not depends on $dependency';
      }
    }
    return null;
  }
}
