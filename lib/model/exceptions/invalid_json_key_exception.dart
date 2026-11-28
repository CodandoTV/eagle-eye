import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [InvalidJsonKeyException] defines an error for deprecated keys used in
/// the configuration file: `doNotWithPatterns`, `justWithPatterns`, and
/// `noDependsEnabled`.
class InvalidJsonKeyException extends EagleEyeException {
  /// The label of the rule that contains the deprecated key, such as
  /// `Rule #2 ("data-layer")`, when the caller supplies it.
  final String? ruleLabel;

  /// The deprecated key that triggered the error, when known.
  final String? deprecatedKey;

  /// The value that replaces [deprecatedKey], when known.
  final String? replacement;

  /// Creates an [InvalidJsonKeyException].
  ///
  /// Every parameter is optional so existing zero-argument callers keep
  /// working; [ruleLabel], [deprecatedKey], and [replacement] add context to
  /// the migration message.
  InvalidJsonKeyException({
    this.ruleLabel,
    this.deprecatedKey,
    this.replacement,
  }) {
    final buffer = StringBuffer(
      '❌ Invalid keys found in configuration file.',
    );
    if (ruleLabel != null) {
      buffer.write('\n\n$ruleLabel:');
      if (deprecatedKey != null) {
        buffer.write(' "$deprecatedKey" is no longer supported.');
      }
    }
    buffer.write(
      '\n\n'
      'The following keys have been discontinued and are no longer '
      'supported:'
      '\n'
      '• doNotWithPatterns\n'
      '• justWithPatterns\n'
      '• noDependsEnabled\n'
      '\n'
      'To fix this, please update your configuration to use the new naming '
      'convention:\n'
      '  - doNotWithPatterns      →  forbiddenDependencies\n'
      '  - justWithPatterns       →  exclusiveDependencies\n'
      '  - noDependsEnabled       →  dependenciesAllowed: false\n',
    );
    if (deprecatedKey != null && replacement != null) {
      buffer.write(
        '\n'
        'Use "$replacement" instead of "$deprecatedKey".\n',
      );
    }
    super.message = buffer.toString();
  }
}
