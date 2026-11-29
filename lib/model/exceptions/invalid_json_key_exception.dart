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

  /// The snippet that replaces [deprecatedKey], when known, such as
  /// `use "forbiddenDependencies"`.
  final String? replacement;

  /// The key present in the configuration that is a near miss of
  /// [deprecatedKey], when the error was triggered by a typo of a version 1
  /// key rather than by an exact match.
  final String? unknownKey;

  /// Deprecated keys mapped to the snippet that replaces each one.
  ///
  /// The discontinued-key list and the migration table in [message] are
  /// rendered from these entries, so the catalogue stays the single source of
  /// truth. Callers should pass the project catalogue,
  /// `ConfigKeys.deprecatedItemKeys`.
  final Map<String, String> deprecatedKeys;

  /// Creates an [InvalidJsonKeyException].
  ///
  /// Every parameter is optional so existing zero-argument callers keep
  /// working; [ruleLabel], [deprecatedKey], [replacement], [unknownKey], and
  /// [deprecatedKeys] add context to the migration message.
  InvalidJsonKeyException({
    this.ruleLabel,
    this.deprecatedKey,
    this.replacement,
    this.unknownKey,
    this.deprecatedKeys = const {},
  }) {
    final buffer = StringBuffer(
      '❌ Invalid keys found in configuration file.',
    );
    if (ruleLabel != null) {
      buffer.write('\n\n$ruleLabel:');
      final isTypo = unknownKey != null && unknownKey != deprecatedKey;
      if (isTypo) {
        buffer.write(' "$unknownKey" is not a valid key.');
        if (deprecatedKey != null) {
          buffer.write('\nDid you mean "$deprecatedKey"?');
          _writeReplacement(buffer);
        }
      } else if (deprecatedKey != null) {
        buffer.write(' "$deprecatedKey" is no longer supported');
        _writeReplacement(buffer);
      }
    }
    if (deprecatedKeys.isNotEmpty) {
      buffer.write(
        '\n\n'
        'The following keys have been discontinued and are no longer '
        'supported:',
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
    super.message = buffer.toString();
  }

  void _writeReplacement(StringBuffer buffer) {
    buffer.write(replacement == null ? '.' : ' — $replacement.');
  }
}
