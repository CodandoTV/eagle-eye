import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/model/eagle_eye_config.dart';
import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:eagle_eye/util/check_reporter.dart';

/// A matcher finds the configuration item that applies to a given file path.
///
/// The [EagleEyeMatcher] scans through all [EagleEyeConfigItem]s defined
/// in the provided [EagleEyeConfig] and returns the first one whose
/// [filePattern] matches the given file path. It uses [RegexHelper]
/// for regex-based matching.
class EagleEyeMatcher {
  /// The configuration containing all available rule items.
  final EagleEyeConfig config;

  /// Helper class used to perform regex-based pattern matching.
  final RegexHelper regexHelper;

  /// Optional callback used to report each file pattern checked.
  final CheckReporter? onCheck;

  /// Creates a new [EagleEyeMatcher] instance with the provided [config],
  /// [regexHelper], and optional [onCheck] reporter.
  EagleEyeMatcher({
    required this.config,
    required this.regexHelper,
    this.onCheck,
  });

  /// Finds the first directive [EagleEyeConfigItem] whose [filePattern]
  /// matches the given [filePath].
  ///
  /// Pure instantiation rules (rules that configure `instantiationAllowedFiles`
  /// without any directive constraint) are skipped here and returned by
  /// [findInstantiationRules].
  ///
  /// Returns the matching [EagleEyeConfigItem] if found,
  /// or `null` if no configuration item matches.
  EagleEyeConfigItem? find(String filePath) {
    for (var configurationItem in config.items) {
      final filePattern = configurationItem.filePattern;
      final isPureInstantiationRule =
          configurationItem.hasInstantiationAllowedFiles &&
          !configurationItem.forbidsAllImports &&
          !configurationItem.hasForbiddenDependencies &&
          !configurationItem.hasExclusiveDependencies;
      if (filePattern == null || isPureInstantiationRule) {
        continue;
      }
      bool configItemFounded = regexHelper.matchesPattern(
        filePath,
        filePattern,
      );
      onCheck?.call(
        '  filePattern "$filePattern" vs "$filePath": '
        '${configItemFounded ? 'match' : 'no match'}',
      );
      if (configItemFounded) {
        final ruleLabel = configurationItem.name ?? filePattern;
        onCheck?.call('  rule "$ruleLabel" selected');
        return configurationItem;
      }
    }
    return null;
  }

  /// Finds every instantiation [EagleEyeConfigItem] that applies to
  /// [filePath].
  ///
  /// A rule applies when `hasInstantiationAllowedFiles` is true and either its
  /// `filePattern` is `null` (global rule) or matches [filePath].
  List<EagleEyeConfigItem> findInstantiationRules(String filePath) {
    final matches = <EagleEyeConfigItem>[];
    for (var item in config.items) {
      if (!item.hasInstantiationAllowedFiles) {
        continue;
      }
      final filePattern = item.filePattern;
      if (filePattern == null ||
          regexHelper.matchesPattern(filePath, filePattern)) {
        final ruleLabel = item.name ?? filePattern ?? 'global-instantiation';
        onCheck?.call('  instantiation rule "$ruleLabel" selected');
        matches.add(item);
      }
    }
    return matches;
  }
}
