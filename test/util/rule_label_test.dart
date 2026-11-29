import 'package:eagle_eye/util/rule_label.dart';
import 'package:test/test.dart';

void main() {
  group('formatRuleLabel', () {
    test('omits the name when it is null', () {
      expect(formatRuleLabel(0, null), 'Rule #1');
    });

    test('omits the name when it is empty', () {
      expect(formatRuleLabel(2, ''), 'Rule #3');
    });

    test('omits the name when it is whitespace only', () {
      expect(formatRuleLabel(0, '   '), 'Rule #1');
    });

    test('includes the name', () {
      expect(formatRuleLabel(1, 'data-layer'), 'Rule #2 ("data-layer")');
    });

    test('trims the name it includes', () {
      expect(formatRuleLabel(0, '  screen  '), 'Rule #1 ("screen")');
    });
  });
}
