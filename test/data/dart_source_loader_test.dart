import 'dart:io';

import 'package:eagle_eye/data/dart_source_loader.dart';
import 'package:eagle_eye/model/exceptions/unreadable_file_exception.dart';
import 'package:test/test.dart';

import '../support/file_permissions.dart';

void main() {
  group('DartSourceLoader', () {
    late DartSourceLoader loader;
    late Directory directory;

    setUp(() {
      loader = DartSourceLoader();
      directory = Directory.systemTemp.createTempSync('eagle_eye_loader');
    });

    tearDown(() {
      directory.deleteSync(recursive: true);
    });

    String writeSource(String name, String content) {
      final file = File('${directory.path}/$name')..writeAsStringSync(content);
      return file.path;
    }

    test('parses a Dart file into a compilation unit', () {
      final path = writeSource(
        'sample.dart',
        "import 'package:eagle_eye/service_locator.dart';",
      );

      final source = loader.load(path);

      expect(source.unit.directives, hasLength(1));
      expect(source.syntaxErrors, isEmpty);
      expect(source.hasSyntaxErrors, isFalse);
    });

    test('keeps imports parsed before a syntax error', () {
      final path = writeSource(
        'broken.dart',
        "import 'package:app/data/x.dart';\nclass {{{ oops\n",
      );

      final source = loader.load(path);

      expect(source.hasSyntaxErrors, isTrue);
      expect(source.unit.directives, hasLength(1));
    });

    test('returns an empty unit when the syntax error precedes the import', () {
      final path = writeSource(
        'broken_first.dart',
        "class {{{ oops\nimport 'package:app/data/x.dart';\n",
      );

      final source = loader.load(path);

      expect(source.hasSyntaxErrors, isTrue);
      expect(source.unit.directives, isEmpty);
    });

    test('reports a missing file as unreadable with the OS reason', () {
      final path = '${directory.path}/missing.dart';

      expect(
        () => loader.load(path),
        throwsA(
          isA<UnreadableFileException>()
              .having((exception) => exception.path, 'path', path)
              // The reason must carry `dart:io`'s operating-system
              // description instead of the analyzer's generic wrapper
              // message, which drops `osError`.
              .having((exception) => exception.reason, 'reason', isNotEmpty)
              .having(
                (exception) => exception.reason,
                'reason',
                isNot('Cannot open file'),
              ),
        ),
      );
    });

    test(
      'reports a file without read permission as unreadable',
      () {
        final path = writeSource(
          'unreadable.dart',
          "import 'package:app/data/x.dart';",
        );
        final chmod = Process.runSync('chmod', ['000', path]);
        addTearDown(() => Process.runSync('chmod', ['644', path]));
        expect(chmod.exitCode, 0, reason: 'chmod must block reads');
        if (canRead(path)) {
          markTestSkipped('this process ignores file permissions');
          return;
        }

        expect(
          () => loader.load(path),
          throwsA(isA<UnreadableFileException>()),
        );
      },
      skip: Platform.isWindows ? 'chmod is not available on Windows' : false,
    );
  });
}
