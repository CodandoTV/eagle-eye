import 'package:eagle_eye/analyzer/import_uri_resolver.dart';
import 'package:test/test.dart';

void main() {
  group('ImportUriResolver', () {
    const resolver = ImportUriResolver(applicationName: 'shop');

    ResolvedImport? resolve(
      String uri, {
      String filePath = 'lib/domain/use_case.dart',
    }) {
      return resolver.resolve(filePath: filePath, uri: uri);
    }

    test('resolves a package import of the application', () {
      final result = resolve('package:shop/data/repo.dart');

      expect(result?.canonicalPath, 'lib/data/repo.dart');
      expect(result?.packageUri, 'package:shop/data/repo.dart');
    });

    test('excludes imports from other packages', () {
      expect(resolve('package:flutter/material.dart'), isNull);
    });

    test('excludes lookalike package names', () {
      expect(resolve('package:shop_ui/button.dart'), isNull);
      expect(resolve('package:workshop/utils.dart'), isNull);
      expect(resolve('package:myshop/utils.dart'), isNull);
    });

    test('excludes dart URIs', () {
      expect(resolve('dart:async'), isNull);
    });

    test('excludes URIs with another scheme', () {
      expect(resolve('file:/tmp/repo.dart'), isNull);
      expect(resolve('https://example.com/repo.dart'), isNull);
    });

    test('resolves a dot-prefixed sibling import', () {
      final result = resolve('./helper.dart');

      expect(result?.canonicalPath, 'lib/domain/helper.dart');
      expect(result?.packageUri, 'package:shop/domain/helper.dart');
    });

    test('resolves a bare sibling import', () {
      final result = resolve('helper.dart');

      expect(result?.canonicalPath, 'lib/domain/helper.dart');
    });

    test('resolves a parent import', () {
      final result = resolve('../data/repo.dart');

      expect(result?.canonicalPath, 'lib/data/repo.dart');
      expect(result?.packageUri, 'package:shop/data/repo.dart');
    });

    test('resolves a multi-level parent import', () {
      final result = resolve(
        '../../data/repo.dart',
        filePath: 'lib/domain/deep/use_case.dart',
      );

      expect(result?.canonicalPath, 'lib/data/repo.dart');
    });

    test('excludes a relative import that escapes lib', () {
      expect(resolve('../../tool/helper.dart'), isNull);
      expect(resolve('../helper.dart', filePath: 'lib/use_case.dart'), isNull);
    });

    test('excludes an empty URI', () {
      expect(resolve(''), isNull);
    });

    test('excludes a package URI that targets the package root', () {
      expect(resolve('package:shop'), isNull);
      expect(resolve('package:shop/'), isNull);
    });

    test('excludes a package URI that escapes lib', () {
      expect(resolve('package:shop/../repo.dart'), isNull);
    });

    test('ignores query and fragment when resolving', () {
      final result = resolve('package:shop/data/repo.dart?x=1#frag');

      expect(result?.canonicalPath, 'lib/data/repo.dart');
    });

    test('excludes a URI that names a directory', () {
      expect(resolve('package:shop/data/'), isNull);
      expect(resolve('../data/'), isNull);
    });

    test('decodes percent-encoded paths before canonicalizing', () {
      final fromPackage = resolve('package:shop/data/my%20repo.dart');
      final fromRelative = resolve('../data/my%20repo.dart');
      final fromRawSpace = resolve('package:shop/data/my repo.dart');

      expect(fromPackage?.canonicalPath, 'lib/data/my repo.dart');
      expect(fromRelative?.canonicalPath, 'lib/data/my repo.dart');
      expect(fromRawSpace?.canonicalPath, 'lib/data/my repo.dart');
    });
  });
}
