import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [UnreadableFileException] defines an exception when a file exists but
/// cannot be read, for example because of missing permissions or a broken
/// link.
///
/// The launcher reports the path and skips the file when it is a Dart source
/// file, and stops the run when it is the configuration file or
/// `pubspec.yaml`.
class UnreadableFileException extends EagleEyeException {
  /// The path of the file that could not be read.
  final String path;

  /// The operating-system description of the failure.
  final String reason;

  /// Creates an [UnreadableFileException] for [path] with the given [reason].
  UnreadableFileException(this.path, this.reason) {
    super.message = '❌ Unable to read "$path". ($reason)';
  }
}
