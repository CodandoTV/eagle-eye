import 'package:eagle_eye/analyzer/checker/instantiation_rule_checker.dart';
import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:test/test.dart';

void main() {
  group('InstantiationRuleChecker', () {
    late InstantiationRuleChecker checker;

    setUp(() {
      checker = InstantiationRuleChecker(RegexHelper());
    });

    test('isFileAllowed returns true when a pattern matches', () {
      expect(
        checker.isFileAllowed(
          filePath: 'lib/di/dependency_injection.dart',
          allowedFilePatterns: ['*dependency_injection.dart'],
        ),
        isTrue,
      );
    });

    test('isFileAllowed returns false when no pattern matches', () {
      expect(
        checker.isFileAllowed(
          filePath: 'lib/ui/home_viewmodel.dart',
          allowedFilePatterns: ['*dependency_injection.dart'],
        ),
        isFalse,
      );
    });

    test('check returns null when typeName matches allowedInstantiations', () {
      final result = checker.check(
        filePath: 'lib/ui/home_viewmodel.dart',
        typeName: 'Duration',
        constructorTarget: 'Duration.zero',
        allowedInstantiations: ['Duration'],
      );

      expect(result, isNull);
    });

    test(
      'check returns null when constructorTarget matches allowedInstantiations',
      () {
        final result = checker.check(
          filePath: 'lib/ui/home_viewmodel.dart',
          typeName: 'DateTime',
          constructorTarget: 'DateTime.now',
          allowedInstantiations: ['DateTime.now'],
        );

        expect(result, isNull);
      },
    );

    test('check returns violation description when not allowed', () {
      final result = checker.check(
        filePath: 'lib/ui/home_viewmodel.dart',
        typeName: 'ApiClient',
        constructorTarget: 'ApiClient',
        allowedInstantiations: ['Duration'],
      );

      expect(
        result,
        'lib/ui/home_viewmodel.dart should not instantiate ApiClient',
      );
    });
  });
}
