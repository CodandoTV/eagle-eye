import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/util/check_reporter.dart';

/// Validates whether a file imports only allowed dependencies.
///
/// An import is valid when it matches **any** of the exclusive (allow-only)
/// patterns. A file that imports nothing is also valid, since there is no
/// import to check. Returns a description string if a violation is found.
///
/// An empty [justWithPatterns] constrains nothing, so every import is allowed:
/// the check returns `null` instead of reporting `should depend only on []`.
class ExclusiveDependenciesRuleChecker {
  /// Helper used for regex-based pattern matching.
  RegexHelper regexHelper;

  /// Optional callback used to report each pattern checked.
  final CheckReporter? onCheck;

  /// Creates a new [ExclusiveDependenciesRuleChecker] with the given
  /// [regexHelper] and optional [onCheck] reporter.
  ExclusiveDependenciesRuleChecker(this.regexHelper, {this.onCheck});

  /// Checks if [dependency] conforms to the specified
  /// [justWithPatterns] for the given [filePath].
  ///
  /// [dependency] is EagleEye's canonical internal form (for example
  /// `lib/data/repo.dart`). [packageUri] is the equivalent
  /// `package:<app>/...` form, so patterns written in either style match the
  /// same dependency.
  ///
  /// Returns `null` as soon as the import matches any allowed pattern, or a
  /// violation description if it matches none of them. An empty
  /// [justWithPatterns] allows every import.
  String? check({
    required List<String> justWithPatterns,
    required String dependency,
    String? packageUri,
    required String filePath,
  }) {
    if (justWithPatterns.isEmpty) {
      return null;
    }
    final dependencies = packageUri == null
        ? <String>[dependency]
        : <String>[dependency, packageUri];
    for (var justWithItem in justWithPatterns) {
      var matches = dependencies.any(
        (form) => regexHelper.matchesPattern(form, justWithItem),
      );
      onCheck?.call(
        '    allowed pattern "$justWithItem": '
        '${matches ? 'match -> allowed' : 'no match'}',
      );
      if (matches == true) {
        return null;
      }
    }
    return '$filePath should depend only on $justWithPatterns';
  }
}
