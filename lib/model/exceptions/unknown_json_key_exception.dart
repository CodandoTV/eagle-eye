import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [UnknownJsonKeyException] defines an error for a configuration key that
/// Eagle Eye does not recognize, such as a misspelled `filePattern`.
class UnknownJsonKeyException extends EagleEyeException {
  /// The label of the rule that contains the unknown key, such as
  /// `Rule #1 ("data-layer")`.
  final String ruleLabel;

  /// The key that is not part of the configuration format.
  final String unknownKey;

  /// The keys accepted inside a rule item.
  final List<String> validKeys;

  /// The closest valid key, when one is close enough to suggest.
  final String? suggestion;

  /// Creates an [UnknownJsonKeyException] for [unknownKey] inside
  /// [ruleLabel], suggesting [suggestion] when one is available.
  UnknownJsonKeyException({
    required this.ruleLabel,
    required this.unknownKey,
    required this.validKeys,
    this.suggestion,
  }) {
    final buffer = StringBuffer('❌ Unknown configuration key.\n\n')
      ..write('$ruleLabel: unknown key "$unknownKey".');
    if (suggestion != null) {
      buffer.write(' Did you mean "$suggestion"?');
    }
    buffer
      ..write('\n\n')
      ..write('Valid keys: ${validKeys.join(', ')}.\n');
    super.message = buffer.toString();
  }
}
