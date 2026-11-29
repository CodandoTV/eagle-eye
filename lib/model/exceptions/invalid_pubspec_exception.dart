import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [InvalidPubspecException] defines an exception when `pubspec.yaml` exists
/// but its content is not valid YAML.
class InvalidPubspecException extends EagleEyeException {
  /// The YAML parser description of the problem, including its location when
  /// the parser reports one.
  final String details;

  /// Creates an [InvalidPubspecException] with the given [details].
  InvalidPubspecException(this.details) {
    super.message = '❌ Unable to read pubspec.yaml.\n\n'
        '$details\n\n'
        'Fix the YAML syntax and run EagleEye again.';
  }
}
