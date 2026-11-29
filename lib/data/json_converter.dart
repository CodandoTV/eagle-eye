import 'dart:convert';

import 'package:eagle_eye/data/config_item_mapper.dart';
import 'package:eagle_eye/data/config_key_suggester.dart';
import 'package:eagle_eye/data/config_keys.dart';
import 'package:eagle_eye/model/eagle_eye_config.dart';
import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:eagle_eye/model/exceptions/invalid_config_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_json_key_exception.dart';
import 'package:eagle_eye/model/exceptions/unknown_json_key_exception.dart';
import 'package:eagle_eye/util/rule_label.dart';

/// A utility class that converts JSON configuration data
/// into [EagleEyeConfig] and [EagleEyeConfigItem] objects.
///
/// The [JsonConverter] is responsible for parsing the `eagle_eye_config.json`
/// file and safely mapping its contents into structured models used by
/// the Eagle Eye rule enforcement system.
///
/// It supports the following keys:
/// - `dependenciesAllowed` — disables all imports when `false`
/// - `forbiddenDependencies` — defines forbidden dependency patterns
/// - `exclusiveDependencies` — defines allowed dependency patterns
/// - `filePattern` — defines which files the rule applies to
/// - `name` — optional human-readable rule name
class JsonConverter {
  /// Creates a new [JsonConverter].
  JsonConverter({required ConfigItemMapper mapper}) {
   _mapper = mapper;
  }

  late ConfigItemMapper _mapper;

  void _checkKeys(
    Map<String, dynamic> json, {
    required String ruleLabel,
  }) {
    for (final key in json.keys) {
      final replacement = ConfigKeys.deprecatedItemKeys[key];
      if (replacement != null) {
        throw InvalidJsonKeyException(
          ruleLabel: ruleLabel,
          deprecatedKey: key,
          replacement: replacement,
          deprecatedKeys: ConfigKeys.deprecatedItemKeys,
        );
      }
      if (!ConfigKeys.validItemKeys.contains(key)) {
        // A near miss of a valid key keeps the "Did you mean" suggestion;
        // a near miss of a version 1 key points at its replacement.
        final validSuggestion = ConfigKeySuggester.suggest(
          unknownKey: key,
          candidates: ConfigKeys.validItemKeys,
        );
        if (validSuggestion != null) {
          throw UnknownJsonKeyException(
            ruleLabel: ruleLabel,
            unknownKey: key,
            validKeys: ConfigKeys.validItemKeys,
            suggestion: validSuggestion,
          );
        }
        final deprecatedSuggestion = ConfigKeySuggester.suggest(
          unknownKey: key,
          candidates: ConfigKeys.deprecatedItemKeys.keys.toList(),
        );
        if (deprecatedSuggestion != null) {
          throw InvalidJsonKeyException(
            ruleLabel: ruleLabel,
            deprecatedKey: deprecatedSuggestion,
            replacement:
                ConfigKeys.deprecatedItemKeys[deprecatedSuggestion],
            unknownKey: key,
            deprecatedKeys: ConfigKeys.deprecatedItemKeys,
          );
        }
        throw UnknownJsonKeyException(
          ruleLabel: ruleLabel,
          unknownKey: key,
          validKeys: ConfigKeys.validItemKeys,
        );
      }
    }
  }

  /// Converts a JSON string ([jsonText]) into an [EagleEyeConfig] object.
  ///
  /// The JSON is expected to be an array of configuration items.
  /// Throws an [InvalidConfigException] when the JSON is malformed, when the
  /// top-level value is not an array, or when a rule cannot be parsed.
  EagleEyeConfig convert(String jsonText) {
    late final dynamic jsonData;
    try {
      jsonData = jsonDecode(jsonText);
    } on FormatException catch (e) {
      throw InvalidConfigException(
        'The configuration file is not valid JSON: ${e.message}',
      );
    }

    if (jsonData is! List) {
      throw InvalidConfigException(
        'The configuration file must contain a JSON array of rules.',
      );
    }

    List<EagleEyeConfigItem> eagleConfigItems = [];
    for (var index = 0; index < jsonData.length; index++) {
      final dynamic jsonDataItem = jsonData[index];
      if (jsonDataItem is! Map<String, dynamic>) {
        throw InvalidConfigException(
          'Rule #${index + 1} must be a JSON object.',
        );
      }

      final rawName = jsonDataItem[ConfigKeys.nameEagleItemKey];
      _checkKeys(
        jsonDataItem,
        ruleLabel: formatRuleLabel(index, rawName is String ? rawName : null),
      );

      try {
        EagleEyeConfigItem configItem = _mapper.map(jsonDataItem);
        eagleConfigItems.add(configItem);
      } on InvalidConfigException catch (e) {
        throw InvalidConfigException('Rule #${index + 1}: ${e.details}');
      }
    }
    return EagleEyeConfig(items: eagleConfigItems);
  }
}
