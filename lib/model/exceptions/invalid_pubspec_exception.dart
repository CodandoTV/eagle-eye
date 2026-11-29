import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [InvalidPubspecException] defines an exception when the pubspec file exists
/// but its content is not valid YAML.
class InvalidPubspecException extends EagleEyeException {
  /// The path of the pubspec file whose content is not valid YAML.
  final String path;

  /// The YAML parser description of the problem, including its location when
  /// the parser reports one.
  final String details;

  /// Creates an [InvalidPubspecException] for [path] with the given [details].
  InvalidPubspecException(this.path, this.details) {
    super.message = '❌ Unable to read "$path".\n\n'
        '$details\n\n'
        'Fix the YAML syntax and run EagleEye again.';
  }
}
