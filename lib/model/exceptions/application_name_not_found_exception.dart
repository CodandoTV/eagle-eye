import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';

/// [ApplicationNameNotFoundException] defines an exception when
/// the application name is not specified at pubspec.yaml file.
///
/// It extends [EagleEyeException] so the launcher reports it as a friendly
/// message instead of letting it escape as an uncaught exception.
class ApplicationNameNotFoundException extends EagleEyeException {
  /// Creates [ApplicationNameNotFoundException] object
  ApplicationNameNotFoundException() {
    super.message = '❌ Unable to detect the name of your app. '
        'Please define it in your pubspec.yaml.';
  }
}
