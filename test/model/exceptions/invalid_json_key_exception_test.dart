import 'package:eagle_eye/model/exceptions/invalid_json_key_exception.dart';
import 'package:test/test.dart';

void main() {
  group('InvalidJsonKeyException', () {
    test('renders the migration table from the supplied catalogue', () {
      final exception = InvalidJsonKeyException(
        ruleLabel: 'Rule #2 ("screen")',
        deprecatedKey: 'oldKey',
        replacement: 'newKey',
        deprecatedKeys: const {'oldKey': 'newKey', 'otherOld': 'otherNew'},
      );

      expect(
        exception.message,
        allOf(
          contains('"oldKey" is no longer supported — newKey'),
          contains('oldKey    →  newKey'),
          contains('otherOld  →  otherNew'),
          isNot(contains('•')),
        ),
      );
      expect(
        exception.message,
        isNot(
          anyOf(
            contains('doNotWithPatterns'),
            contains('justWithPatterns'),
            contains('noDependsEnabled'),
          ),
        ),
      );
    });

    test('renders the catalogue preview for unrelated keys', () {
      final exception = InvalidJsonKeyException(
        deprecatedKeys: const {'one': 'first', 'second': 'second'},
      );

      expect(
        exception.message,
        allOf(
          contains('one     →  first'),
          contains('second  →  second'),
          contains('discontinued'),
        ),
      );
    });

    test('explains a near miss of a deprecated key', () {
      final exception = InvalidJsonKeyException(
        ruleLabel: 'Rule #2 ("screen")',
        unknownKey: 'doNotWithPattern',
        deprecatedKey: 'doNotWithPatterns',
        replacement: 'use "forbiddenDependencies"',
        deprecatedKeys: const {
          'doNotWithPatterns': 'use "forbiddenDependencies"',
        },
      );

      expect(
        exception.message,
        allOf(
          contains('"doNotWithPattern" is not a valid key'),
          contains('Did you mean "doNotWithPatterns"?'),
          contains('use "forbiddenDependencies"'),
        ),
      );
    });

    test('omits the table when no catalogue is supplied', () {
      final exception = InvalidJsonKeyException();

      expect(exception.message, contains('Invalid keys found'));
      expect(exception.message, isNot(contains('discontinued')));
    });
  });
}
