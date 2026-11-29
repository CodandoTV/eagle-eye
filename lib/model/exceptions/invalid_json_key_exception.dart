import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [InvalidJsonKeyException] defines an error for deprecated keys used in
/// the configuration file, such as `doNotWithPatterns`, `justWithPatterns`,
/// and `noDependsEnabled`.
class InvalidJsonKeyException extends EagleEyeException {
  /// The label of the rule that contains the deprecated key, such as
  /// `Rule #2 ("data-layer")`, when the caller supplies it.
  final String? ruleLabel;

  /// The deprecated key that triggered the error, when known.
  final String? deprecatedKey;

  /// The value that replaces [deprecatedKey], when known.
  final String? replacement;

  /// Deprecated keys mapped to the value that replaces each one.
  ///
  /// The discontinued-key list and the migration table in [message] are
  /// rendered from these entries, so the catalogue stays the single source of
  /// truth. Callers should pass the project catalogue,
  /// `ConfigKeys.deprecatedItemKeys`.
  final Map<String, String> deprecatedKeys;

  /// Creates an [InvalidJsonKeyException].
  ///
  /// Every parameter is optional so existing zero-argument callers keep
  /// working; [ruleLabel], [deprecatedKey], [replacement], and
  /// [deprecatedKeys] add context to the migration message.
  InvalidJsonKeyException({
    this.ruleLabel,
    this.deprecatedKey,
    this.replacement,
    this.deprecatedKeys = const {},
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
    if (deprecatedKeys.isNotEmpty) {
      buffer.write(
        '\n\n'
        'The following keys have been discontinued and are no longer '
        'supported:',
      );
      for (final key in deprecatedKeys.keys) {
        buffer.write('\n• $key');
      }
      buffer.write(
        '\n\n'
        'To fix this, please update your configuration to use the new naming '
        'convention:',
      );
      final keyWidth = deprecatedKeys.keys.fold(
        0,
        (width, key) => key.length > width ? key.length : width,
      );
      for (final entry in deprecatedKeys.entries) {
        buffer.write(
          '\n  - ${entry.key.padRight(keyWidth)}  →  ${entry.value}',
        );
      }
      buffer.write('\n');
    }
    if (deprecatedKey != null && replacement != null) {
      buffer.write(
        '\n'
        'Use "$replacement" instead of "$deprecatedKey".\n',
      );
    }
    super.message = buffer.toString();
  }
}
