import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:test/test.dart';

void main() {
  group('EagleEyeConfigItem', () {
    group('forbidsAllImports', () {
      test('is false when dependenciesAllowed is omitted', () {
        final item = EagleEyeConfigItem(filePattern: '*/model/*');

        expect(item.forbidsAllImports, isFalse);
      });

      test('is false when dependenciesAllowed is true', () {
        final item = EagleEyeConfigItem(
          filePattern: '*/model/*',
          dependenciesAllowed: true,
        );

        expect(item.forbidsAllImports, isFalse);
      });

      test('is true when dependenciesAllowed is false', () {
        final item = EagleEyeConfigItem(
          filePattern: '*/model/*',
          dependenciesAllowed: false,
        );

        expect(item.forbidsAllImports, isTrue);
      });
    });

    group('hasForbiddenDependencies', () {
      test('is false when forbiddenDependencies is omitted', () {
        final item = EagleEyeConfigItem(filePattern: '*/model/*');

        expect(item.hasForbiddenDependencies, isFalse);
      });

      test('is false when forbiddenDependencies is empty', () {
        final item = EagleEyeConfigItem(
          filePattern: '*/model/*',
          forbiddenDependencies: [],
        );

        expect(item.hasForbiddenDependencies, isFalse);
      });

      test('is true when forbiddenDependencies lists a pattern', () {
        final item = EagleEyeConfigItem(
          filePattern: '*/model/*',
          forbiddenDependencies: ['*_data.dart'],
        );

        expect(item.hasForbiddenDependencies, isTrue);
      });
    });

    group('hasExclusiveDependencies', () {
      test('is false when exclusiveDependencies is omitted', () {
        final item = EagleEyeConfigItem(filePattern: '*/model/*');

        expect(item.hasExclusiveDependencies, isFalse);
      });

      test('is false when exclusiveDependencies is empty', () {
        final item = EagleEyeConfigItem(
          filePattern: '*/model/*',
          exclusiveDependencies: [],
        );

        expect(item.hasExclusiveDependencies, isFalse);
      });

      test('is true when exclusiveDependencies lists a pattern', () {
        final item = EagleEyeConfigItem(
          filePattern: '*/model/*',
          exclusiveDependencies: ['*_widget.dart'],
        );

        expect(item.hasExclusiveDependencies, isTrue);
      });
    });

    group('hasInstantiationAllowedFiles', () {
      test('is false when instantiationAllowedFiles is omitted', () {
        final item = EagleEyeConfigItem();

        expect(item.hasInstantiationAllowedFiles, isFalse);
      });

      test('is false when instantiationAllowedFiles is empty', () {
        final item = EagleEyeConfigItem(instantiationAllowedFiles: []);

        expect(item.hasInstantiationAllowedFiles, isFalse);
      });

      test('is true when instantiationAllowedFiles lists a pattern', () {
        final item = EagleEyeConfigItem(
          instantiationAllowedFiles: ['*dependency_injection.dart'],
        );

        expect(item.hasInstantiationAllowedFiles, isTrue);
      });
    });

    group('hasAllowedInstantiations', () {
      test('is false when allowedInstantiations is omitted', () {
        final item = EagleEyeConfigItem();

        expect(item.hasAllowedInstantiations, isFalse);
      });

      test('is false when allowedInstantiations is empty', () {
        final item = EagleEyeConfigItem(allowedInstantiations: []);

        expect(item.hasAllowedInstantiations, isFalse);
      });

      test('is true when allowedInstantiations lists a pattern', () {
        final item = EagleEyeConfigItem(
          allowedInstantiations: ['Duration', '*Exception'],
        );

        expect(item.hasAllowedInstantiations, isTrue);
      });
    });
  });
}
