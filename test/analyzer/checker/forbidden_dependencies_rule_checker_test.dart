import 'package:eagle_eye/analyzer/checker/forbidden_dependencies_rule_checker.dart';
import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:test/test.dart';

void main() {
  group('ForbiddenDependenciesRuleChecker', () {
    test('returns description when a pattern matches', () {
      final regexHelper = RegexHelper();
      final checker = ForbiddenDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        noDepsWithPatterns: ['*repository.dart'],
        dependency: 'my_repository.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(
        result,
        'lib/my_screen.dart should not depends on my_repository.dart',
      );
    });

    test('returns null when no patterns match', () {
      final regexHelper = RegexHelper();
      final checker = ForbiddenDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        noDepsWithPatterns: ['*repository.dart'],
        dependency: 'my_helper_class.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(result, isNull);
    });

    test('reports each forbidden pattern checked until a match', () {
      final messages = <String>[];
      final checker = ForbiddenDependenciesRuleChecker(
        RegexHelper(),
        onCheck: messages.add,
      );

      checker.check(
        noDepsWithPatterns: ['*repository.dart', '*service.dart'],
        dependency: 'my_service.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(messages, [
        '    forbidden pattern "*repository.dart": no match',
        '    forbidden pattern "*service.dart": match -> violation',
      ]);
    });

    test('matches a pattern through the package form of a dependency', () {
      final checker = ForbiddenDependenciesRuleChecker(RegexHelper());

      final result = checker.check(
        noDepsWithPatterns: ['package:shop/data/*'],
        dependency: 'lib/data/repo.dart',
        packageUri: 'package:shop/data/repo.dart',
        filePath: 'lib/domain/use_case.dart',
      );

      expect(
        result,
        'lib/domain/use_case.dart should not depends on lib/data/repo.dart',
      );
    });

    test('matches a pattern through the canonical form of a dependency', () {
      final checker = ForbiddenDependenciesRuleChecker(RegexHelper());

      final result = checker.check(
        noDepsWithPatterns: ['lib/data/*'],
        dependency: 'lib/data/repo.dart',
        packageUri: 'package:shop/data/repo.dart',
        filePath: 'lib/domain/use_case.dart',
      );

      expect(result, isNotNull);
    });

    test('does not match a lookalike package pattern', () {
      final checker = ForbiddenDependenciesRuleChecker(RegexHelper());

      final result = checker.check(
        noDepsWithPatterns: ['package:shop_ui/*'],
        dependency: 'lib/data/repo.dart',
        packageUri: 'package:shop/data/repo.dart',
        filePath: 'lib/domain/use_case.dart',
      );

      expect(result, isNull);
    });

    test('reports one line per pattern when both forms are tested', () {
      final messages = <String>[];
      final checker = ForbiddenDependenciesRuleChecker(
        RegexHelper(),
        onCheck: messages.add,
      );

      checker.check(
        noDepsWithPatterns: ['*repository.dart'],
        dependency: 'lib/data/repo.dart',
        packageUri: 'package:shop/data/repo.dart',
        filePath: 'lib/domain/use_case.dart',
      );

      expect(messages, [
        '    forbidden pattern "*repository.dart": no match',
      ]);
    });
  });
}
