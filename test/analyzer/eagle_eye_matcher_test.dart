import 'package:eagle_eye/analyzer/eagle_eye_matcher.dart';
import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/data/file_helper.dart';
import 'package:eagle_eye/model/eagle_eye_config.dart';
import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:test/test.dart';

// --- Tests ---
void main() {
  group('EagleEyeMatcher', () {
    late RegexHelper regexHelper;

    setUp(() {
      regexHelper = RegexHelper();
    });

    test('returns matching config item when pattern matches', () {
      final item = EagleEyeConfigItem(
        filePattern: '*screen.dart',
      );
      final config = EagleEyeConfig(items: [item]);

      final matcher = EagleEyeMatcher(
        config: config,
        regexHelper: regexHelper,
      );

      final result = matcher.find('home_screen.dart');

      expect(result, equals(item));
    });

    test('returns null when no patterns match', () {
      final item = EagleEyeConfigItem(filePattern: '*widget.dart');
      final config = EagleEyeConfig(items: [item]);

      final matcher = EagleEyeMatcher(
        config: config,
        regexHelper: regexHelper,
      );

      final result = matcher.find('home_screen.dart');

      expect(result, isNull);
    });

    test('returns first matching item when multiple match', () {
      final item1 = EagleEyeConfigItem(filePattern: '*screen.dart');
      final item2 = EagleEyeConfigItem(filePattern: '*home.dart');
      final config = EagleEyeConfig(items: [item1, item2]);

      final matcher = EagleEyeMatcher(
        config: config,
        regexHelper: regexHelper,
      );

      final result = matcher.find('home_screen.dart');

      // The first matching item should be returned
      expect(result, equals(item1));
    });

    test('reports each file pattern checked', () {
      final messages = <String>[];
      final item1 = EagleEyeConfigItem(
        filePattern: '*widget.dart',
        name: 'widgets',
      );
      final item2 = EagleEyeConfigItem(filePattern: '*screen.dart');
      final config = EagleEyeConfig(items: [item1, item2]);

      final matcher = EagleEyeMatcher(
        config: config,
        regexHelper: regexHelper,
        onCheck: messages.add,
      );

      final result = matcher.find('home_screen.dart');

      expect(result, equals(item2));
      expect(messages, [
        '  filePattern "*widget.dart" vs "home_screen.dart": no match',
        '  filePattern "*screen.dart" vs "home_screen.dart": match',
        '  rule "*screen.dart" selected',
      ]);
    });

    test('matches the canonical form of a Windows-style path', () {
      final item = EagleEyeConfigItem(filePattern: 'lib/domain/*');
      final config = EagleEyeConfig(items: [item]);
      final matcher = EagleEyeMatcher(
        config: config,
        regexHelper: regexHelper,
      );

      final canonicalPath = FileHelper().toCanonicalPath(
        r'lib\domain\user.dart',
      );

      expect(matcher.find(canonicalPath), equals(item));
    });

    test('findInstantiationRules returns global and matching rules', () {
      final directiveRule = EagleEyeConfigItem(
        filePattern: '*_viewmodel.dart',
        forbiddenDependencies: ['*_screen.dart'],
      );
      final globalInstantiationRule = EagleEyeConfigItem(
        instantiationAllowedFiles: ['*dependency_injection.dart'],
        name: 'di-only',
      );
      final scopedOtherRule = EagleEyeConfigItem(
        filePattern: '*_service.dart',
        instantiationAllowedFiles: ['*dependency_injection.dart'],
      );
      final config = EagleEyeConfig(
        items: [directiveRule, globalInstantiationRule, scopedOtherRule],
      );
      final matcher = EagleEyeMatcher(
        config: config,
        regexHelper: regexHelper,
      );

      expect(matcher.find('lib/home_viewmodel.dart'), equals(directiveRule));
      expect(
        matcher.findInstantiationRules('lib/home_viewmodel.dart'),
        equals([globalInstantiationRule]),
      );
    });
  });
}
