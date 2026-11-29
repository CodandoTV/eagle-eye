import 'package:eagle_eye/analyzer/checker/exclusive_dependencies_rule_checker.dart';
import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:test/test.dart';

void main() {
  group('ExclusiveDependenciesRuleChecker', () {
    test('returns description when a pattern does not match', () {
      final regexHelper = RegexHelper();
      final checker = ExclusiveDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        justWithPatterns: ['*repository.dart'],
        dependency: 'my_helper.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(
        result,
        'lib/my_screen.dart should depend only on [*repository.dart]',
      );
    });

    test('returns null when a pattern matches', () {
      final regexHelper = RegexHelper();
      final checker = ExclusiveDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        justWithPatterns: ['*repository.dart'],
        dependency: 'my_repository.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(result, isNull);
    });

    test('returns null when the import matches the second of many patterns',
        () {
      final regexHelper = RegexHelper();
      final checker = ExclusiveDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        justWithPatterns: ['*_viewmodel.dart', '*_widget.dart'],
        dependency: 'my_widget.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(result, isNull);
    });

    test('returns description when the import matches none of many patterns',
        () {
      final regexHelper = RegexHelper();
      final checker = ExclusiveDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        justWithPatterns: ['*_viewmodel.dart', '*_widget.dart'],
        dependency: 'my_helper.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(
        result,
        'lib/my_screen.dart should depend only on '
        '[*_viewmodel.dart, *_widget.dart]',
      );
    });

    test('returns null when the allow-list is empty', () {
      final regexHelper = RegexHelper();
      final checker = ExclusiveDependenciesRuleChecker(regexHelper);

      final result = checker.check(
        justWithPatterns: const [],
        dependency: 'my_helper.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(result, isNull);
    });

    test('reports each exclusive pattern checked until a match', () {
      final messages = <String>[];
      final checker = ExclusiveDependenciesRuleChecker(
        RegexHelper(),
        onCheck: messages.add,
      );

      checker.check(
        justWithPatterns: ['*_viewmodel.dart', '*_widget.dart'],
        dependency: 'my_widget.dart',
        filePath: 'lib/my_screen.dart',
      );

      expect(messages, [
        '    allowed pattern "*_viewmodel.dart": no match',
        '    allowed pattern "*_widget.dart": match -> allowed',
      ]);
    });

    test('allows a dependency matched only through its package form', () {
      final checker = ExclusiveDependenciesRuleChecker(RegexHelper());

      final result = checker.check(
        justWithPatterns: ['package:shop/domain/*'],
        dependency: 'lib/domain/helper.dart',
        packageUri: 'package:shop/domain/helper.dart',
        filePath: 'lib/domain/use_case.dart',
      );

      expect(result, isNull);
    });

    test('violates when neither form matches an allowed pattern', () {
      final checker = ExclusiveDependenciesRuleChecker(RegexHelper());

      final result = checker.check(
        justWithPatterns: ['package:shop_ui/*'],
        dependency: 'lib/data/repo.dart',
        packageUri: 'package:shop/data/repo.dart',
        filePath: 'lib/domain/use_case.dart',
      );

      expect(
        result,
        'lib/domain/use_case.dart should depend only on [package:shop_ui/*]',
      );
    });
  });
}
