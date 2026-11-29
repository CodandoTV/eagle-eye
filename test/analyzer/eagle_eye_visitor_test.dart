import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:eagle_eye/analyzer/eagle_eye_visitor.dart';
import 'package:eagle_eye/analyzer/regex_helper.dart';
import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:eagle_eye/model/violation.dart';
import 'package:test/test.dart';

void main() {
  group('EagleEyeVisitor', () {
    List<Violation> analyze({
      required String source,
      required EagleEyeConfigItem configItem,
      required List<String> messages,
      String filePath = 'lib/model/user.dart',
    }) {
      final unit = parseString(content: source).unit;
      final violations = <Violation>[];

      final visitor = EagleEyeVisitor(
        configItem: configItem,
        filePath: filePath,
        applicationName: 'my_app',
        errorCallback: violations.add,
        regexHelper: RegexHelper(),
        unit: unit,
        onCheck: messages.add,
      );
      unit.visitChildren(visitor);

      return violations;
    }

    test('logs internal imports and skips external imports', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/data/repo.dart';\n"
            "import 'package:flutter/material.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          dependenciesAllowed: false,
          name: 'models-no-imports',
        ),
        messages: messages,
      );

      expect(violations, hasLength(1));
      expect(violations.single.ruleType, RuleType.noImportsAllowed);
      expect(
        messages,
        contains(
          '  internal import "package:my_app/data/repo.dart" (line 1)',
        ),
      );
      expect(
        messages,
        contains('    dependenciesAllowed is false -> violation'),
      );
      expect(
        messages,
        contains(
          '  skipping external import "package:flutter/material.dart" '
          '(line 2)',
        ),
      );
    });

    test('logs every forbidden pattern checked', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/ui/home_screen.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          forbiddenDependencies: ['*_view.dart', '*_screen.dart'],
          name: 'models-no-screens',
        ),
        messages: messages,
      );

      expect(violations, hasLength(1));
      expect(violations.single.ruleType, RuleType.forbiddenDependency);
      expect(
        messages,
        contains('    rule type: forbiddenDependencies'),
      );
      expect(
        messages,
        contains('    forbidden pattern "*_view.dart": no match'),
      );
      expect(
        messages,
        contains(
          '    forbidden pattern "*_screen.dart": match -> violation',
        ),
      );
    });

    test('logs every exclusive pattern checked', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/ui/home_widget.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          exclusiveDependencies: ['*_viewmodel.dart', '*_widget.dart'],
          name: 'models-only-ui',
        ),
        messages: messages,
      );

      expect(violations, isEmpty);
      expect(
        messages,
        contains('    rule type: exclusiveDependencies'),
      );
      expect(
        messages,
        contains('    allowed pattern "*_viewmodel.dart": no match'),
      );
      expect(
        messages,
        contains('    allowed pattern "*_widget.dart": match -> allowed'),
      );
    });

    test('reports a violation when no exclusive pattern matches', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          exclusiveDependencies: ['*_viewmodel.dart', '*_widget.dart'],
          name: 'models-only-ui',
        ),
        messages: messages,
      );

      expect(violations, hasLength(1));
      expect(violations.single.ruleType, RuleType.exclusiveDependency);
      expect(
        messages,
        contains('    allowed pattern "*_widget.dart": no match'),
      );
    });

    test('applies an exclusive rule to relative imports', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import '../data/repo.dart';\n"
            "import '../domain/user_entity.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/model/*',
          exclusiveDependencies: ['package:my_app/data/*'],
          name: 'models-only-data',
        ),
        messages: messages,
        filePath: 'lib/model/user.dart',
      );

      expect(violations, hasLength(1));
      expect(violations.single.ruleType, RuleType.exclusiveDependency);
      expect(violations.single.importUri, '../domain/user_entity.dart');
      expect(
        violations.single.description,
        'lib/model/user.dart should depend only on [package:my_app/data/*]',
      );
      expect(
        messages,
        contains(
          '    allowed pattern "package:my_app/data/*": match -> allowed',
        ),
      );
      expect(
        messages,
        contains(
          '  internal import "../data/repo.dart" -> "lib/data/repo.dart" '
          '(line 1)',
        ),
      );
    });

    test('ignores an empty exclusive list', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          exclusiveDependencies: [],
          name: 'models-only-ui',
        ),
        messages: messages,
      );

      expect(violations, isEmpty);
      expect(
        messages,
        contains('    no dependency constraint configured -> allowed'),
      );
    });

    test('constrains nothing when both dependency lists are empty', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          forbiddenDependencies: [],
          exclusiveDependencies: [],
        ),
        messages: messages,
      );

      expect(violations, isEmpty);
      expect(
        messages,
        contains('    no dependency constraint configured -> allowed'),
      );
    });

    test('enforces a non-empty exclusive list beside an empty forbidden '
        'list', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'package:my_app/ui/home_widget.dart';\n"
            "import 'package:my_app/data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: '*/model/*',
          forbiddenDependencies: [],
          exclusiveDependencies: ['*_widget.dart'],
          name: 'models-only-widgets',
        ),
        messages: messages,
      );

      expect(violations, hasLength(1));
      expect(violations.single.ruleType, RuleType.exclusiveDependency);
      expect(violations.single.importUri, 'package:my_app/data/repo.dart');
      expect(messages, contains('    rule type: exclusiveDependencies'));
    });

    test('reports a relative import like its package spelling', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import '../data/repo.dart';\n"
            "import 'package:my_app/data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/domain/*',
          forbiddenDependencies: ['data/*'],
          name: 'domain-no-data',
        ),
        messages: messages,
        filePath: 'lib/domain/use_case.dart',
      );

      expect(violations, hasLength(2));
      expect(
        violations.map((violation) => violation.ruleType),
        everyElement(RuleType.forbiddenDependency),
      );
      expect(
        violations.map((violation) => violation.description),
        everyElement(
          'lib/domain/use_case.dart should not depends on '
          'lib/data/repo.dart',
        ),
      );
      expect(
        violations.map((violation) => violation.importUri),
        ['../data/repo.dart', 'package:my_app/data/repo.dart'],
      );
    });

    test('resolves sibling imports before matching', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import './repo.dart';\nimport 'helper.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/domain/*',
          forbiddenDependencies: ['lib/domain/*'],
          name: 'domain-no-self',
        ),
        messages: messages,
        filePath: 'lib/domain/use_case.dart',
      );

      expect(violations, hasLength(2));
      expect(
        violations.map((violation) => violation.importUri),
        ['./repo.dart', 'helper.dart'],
      );
    });

    test('resolves a multi-level parent import before matching', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import '../../data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/domain/*',
          forbiddenDependencies: ['lib/data/*'],
          name: 'domain-no-data',
        ),
        messages: messages,
        filePath: 'lib/domain/deep/use_case.dart',
      );

      expect(violations, hasLength(1));
      expect(violations.single.importUri, '../../data/repo.dart');
      expect(
        violations.single.description,
        'lib/domain/deep/use_case.dart should not depends on '
        'lib/data/repo.dart',
      );
    });

    test('reports a relative import when no dependency is allowed', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import '../data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/model/*',
          dependenciesAllowed: false,
          name: 'models-no-imports',
        ),
        messages: messages,
        filePath: 'lib/model/user.dart',
      );

      expect(violations, hasLength(1));
      expect(violations.single.ruleType, RuleType.noImportsAllowed);
      expect(violations.single.importUri, '../data/repo.dart');
    });

    test('matches a package pattern against a relative import', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import '../data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/domain/*',
          forbiddenDependencies: ['package:my_app/data/*'],
          name: 'domain-no-data',
        ),
        messages: messages,
        filePath: 'lib/domain/use_case.dart',
      );

      expect(violations, hasLength(1));
    });

    test('keeps external imports unchecked', () {
      final messages = <String>[];
      final violations = analyze(
        source: "import 'dart:async';\n"
            "import 'package:flutter/material.dart';\n"
            "import 'package:my_app_ui/widget.dart';\n"
            "import 'package:workshop/utils.dart';\n"
            "import 'package:myshop/utils.dart';\n"
            "import '../../tool/helper.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/domain/*',
          dependenciesAllowed: false,
          name: 'domain-no-imports',
        ),
        messages: messages,
        filePath: 'lib/domain/use_case.dart',
      );

      expect(violations, isEmpty);
      expect(
        messages.where((message) => message.startsWith('  skipping external')),
        hasLength(6),
      );
    });

    test('logs the resolved path for relative imports', () {
      final messages = <String>[];
      analyze(
        source: "import '../data/repo.dart';\n"
            "import 'package:my_app/data/repo.dart';\n",
        configItem: EagleEyeConfigItem(
          filePattern: 'lib/domain/*',
          forbiddenDependencies: ['data/*'],
          name: 'domain-no-data',
        ),
        messages: messages,
        filePath: 'lib/domain/use_case.dart',
      );

      expect(
        messages,
        contains(
          '  internal import "../data/repo.dart" -> "lib/data/repo.dart" '
          '(line 1)',
        ),
      );
      expect(
        messages,
        contains(
          '  internal import "package:my_app/data/repo.dart" (line 2)',
        ),
      );
    });
  });
}
