import 'package:eagle_eye/data/config_item_mapper.dart';
import 'package:eagle_eye/data/json_converter.dart';
import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_config_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_json_key_exception.dart';
import 'package:eagle_eye/model/exceptions/unknown_json_key_exception.dart';
import 'package:test/test.dart';

void main() {
  group('JsonConverter', () {
    late JsonConverter converter;

    setUp(() {
      converter = JsonConverter(mapper: ConfigItemMapper());
    });

    Matcher throwsInvalidConfig(String expectedMessage) {
      return throwsA(
        isA<InvalidConfigException>().having(
          (e) => e.message,
          'message',
          contains(expectedMessage),
        ),
      );
    }

    test('converts a valid array of rules', () {
      final config = converter.convert(
        '[{"filePattern": "*_screen.dart", '
        '"forbiddenDependencies": ["*_data.dart"]}]',
      );

      expect(config.items, hasLength(1));
      expect(config.items.first.filePattern, '*_screen.dart');
      expect(config.items.first.forbiddenDependencies, ['*_data.dart']);
    });

    test('rejects malformed JSON', () {
      expect(
        () => converter.convert('not a json'),
        throwsInvalidConfig('not valid JSON'),
      );
    });

    test('rejects a top-level value that is not an array', () {
      expect(
        () => converter.convert('{"filePattern": "*"}'),
        throwsInvalidConfig('must contain a JSON array'),
      );
    });

    test('rejects an item that is not an object', () {
      expect(
        () => converter.convert('[1]'),
        throwsInvalidConfig('Rule #1 must be a JSON object'),
      );
    });

    test('rejects a rule without filePattern', () {
      expect(
        () => converter.convert('[{"name": "no-pattern"}]'),
        throwsInvalidConfig('Rule #1'),
      );
    });

    test('rejects an empty filePattern', () {
      expect(
        () => converter.convert('[{"filePattern": "  "}]'),
        throwsInvalidConfig('filePattern'),
      );
    });

    test('rejects a non-boolean dependenciesAllowed', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "dependenciesAllowed": "false"}]',
        ),
        throwsInvalidConfig('dependenciesAllowed'),
      );
    });

    test('rejects forbiddenDependencies that is not a list', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "forbiddenDependencies": "*_data.dart"}]',
        ),
        throwsInvalidConfig('forbiddenDependencies'),
      );
    });

    test('rejects dependency lists containing non-strings', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "exclusiveDependencies": [1]}]',
        ),
        throwsInvalidConfig('exclusiveDependencies'),
      );
    });

    test('rejects a non-string name', () {
      expect(
        () => converter.convert('[{ "filePattern": "*", "name": 1}]'),
        throwsInvalidConfig('name'),
      );
    });

    test('reports every deprecated key with the migration guidance', () {
      for (final key in [
        'doNotWithPatterns',
        'justWithPatterns',
        'noDependsEnabled',
      ]) {
        expect(
          () => converter.convert('[{"filePattern": "*", "$key": ["*"]}]'),
          throwsA(
            isA<InvalidJsonKeyException>().having(
              (e) => e.message,
              'message',
              allOf(
                contains(key),
                contains('discontinued'),
                contains('forbiddenDependencies'),
              ),
            ),
          ),
          reason: '$key must keep the v1 migration message',
        );
      }
    });

    test('reports a deprecated key with its rule label and replacement', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "name": "first"},'
          '{"filePattern": "*_screen.dart", "name": "screen",'
          ' "doNotWithPatterns": ["*"]}]',
        ),
        throwsA(
          isA<InvalidJsonKeyException>()
              .having((e) => e.ruleLabel, 'ruleLabel', 'Rule #2 ("screen")')
              .having(
                (e) => e.deprecatedKey,
                'deprecatedKey',
                'doNotWithPatterns',
              )
              .having(
                (e) => e.message,
                'message',
                allOf(
                  contains(
                    '"doNotWithPatterns" is no longer supported — '
                    'use "forbiddenDependencies"',
                  ),
                  isNot(contains('Use "forbiddenDependencies" instead of')),
                ),
              )
              .having(
                (e) => 'doNotWithPatterns'.allMatches(e.message).length,
                'occurrences',
                2,
              ),
        ),
      );
    });

    test('renders noDependsEnabled as a setting, not a key', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "noDependsEnabled": true}]',
        ),
        throwsA(
          isA<InvalidJsonKeyException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('set "dependenciesAllowed": false'),
              isNot(contains('Use "dependenciesAllowed: false"')),
            ),
          ),
        ),
      );
    });

    test('labels a whitespace-only name as unnamed', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "name": "   ", "doNotWithPatterns": ["*"]}]',
        ),
        throwsA(
          isA<InvalidJsonKeyException>()
              .having((e) => e.ruleLabel, 'ruleLabel', 'Rule #1')
              .having(
                (e) => e.message,
                'message',
                contains('Rule #1: "doNotWithPatterns"'),
              ),
        ),
      );
    });

    test('points a near miss of a deprecated key at its replacement', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "name": "screen",'
          ' "doNotWithPattern": ["*"]}]',
        ),
        throwsA(
          isA<InvalidJsonKeyException>()
              .having(
                (e) => e.unknownKey,
                'unknownKey',
                'doNotWithPattern',
              )
              .having(
                (e) => e.deprecatedKey,
                'deprecatedKey',
                'doNotWithPatterns',
              )
              .having(
                (e) => e.message,
                'message',
                allOf(
                  contains('"doNotWithPattern" is not a valid key'),
                  contains('Did you mean "doNotWithPatterns"?'),
                  contains('use "forbiddenDependencies"'),
                ),
              ),
        ),
      );
    });

    test('suggests a valid key for a typo with rule context', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*", "name": "data-layer",'
          ' "filepattern": ["x"]}]',
        ),
        throwsA(
          isA<UnknownJsonKeyException>()
              .having(
                (e) => e.ruleLabel,
                'ruleLabel',
                'Rule #1 ("data-layer")',
              )
              .having((e) => e.unknownKey, 'unknownKey', 'filepattern')
              .having((e) => e.suggestion, 'suggestion', 'filePattern')
              .having(
                (e) => e.message,
                'message',
                contains('Did you mean "filePattern"?'),
              ),
        ),
      );
    });

    test('lists valid keys when no suggestion is close enough', () {
      expect(
        () => converter.convert(
          '[{"filePattern": "*"},{"filePattern": "*", "wibble": true}]',
        ),
        throwsA(
          isA<UnknownJsonKeyException>()
              .having((e) => e.ruleLabel, 'ruleLabel', 'Rule #2')
              .having((e) => e.suggestion, 'suggestion', isNull)
              .having(
                (e) => e.message,
                'message',
                allOf(
                  contains('unknown key "wibble"'),
                  contains('Valid keys:'),
                  contains('forbiddenDependencies'),
                  isNot(contains('Did you mean')),
                ),
              ),
        ),
      );
    });

    test('key errors extend EagleEyeException', () {
      final legacy = InvalidJsonKeyException();
      expect(legacy, isA<EagleEyeException>());
      expect(legacy.message, contains('Invalid keys found'));
      expect(
        UnknownJsonKeyException(
          ruleLabel: 'Rule #1',
          unknownKey: 'wibble',
          validKeys: const ['filePattern'],
        ),
        isA<EagleEyeException>(),
      );
    });
  });
}
