import 'package:eagle_eye/data/config_key_suggester.dart';
import 'package:eagle_eye/data/config_keys.dart';
import 'package:test/test.dart';

void main() {
  group('ConfigKeySuggester', () {
    test('suggests the valid key for a different casing', () {
      expect(
        ConfigKeySuggester.suggest(
          unknownKey: 'filepattern',
          candidates: ConfigKeys.validItemKeys,
        ),
        'filePattern',
      );
    });

    test('suggests the valid key for a near miss', () {
      expect(
        ConfigKeySuggester.suggest(
          unknownKey: 'forbiddenDependency',
          candidates: ConfigKeys.validItemKeys,
        ),
        'forbiddenDependencies',
      );
    });

    test('returns null when no candidate is close enough', () {
      expect(
        ConfigKeySuggester.suggest(
          unknownKey: 'wibble',
          candidates: ConfigKeys.validItemKeys,
        ),
        isNull,
      );
    });

    test('returns null when there are no candidates', () {
      expect(
        ConfigKeySuggester.suggest(
          unknownKey: 'filepattern',
          candidates: const [],
        ),
        isNull,
      );
    });

    test('returns the closest candidate among several near misses', () {
      expect(
        ConfigKeySuggester.suggest(
          unknownKey: 'nam',
          candidates: ConfigKeys.validItemKeys,
        ),
        'name',
      );
    });
  });
}
