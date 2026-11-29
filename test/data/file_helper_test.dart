import 'dart:io';

import 'package:eagle_eye/data/file_helper.dart';
import 'package:eagle_eye/model/exceptions/application_name_not_found_exception.dart';
import 'package:eagle_eye/model/exceptions/config_file_not_found_exception.dart';
import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';
import 'package:eagle_eye/model/exceptions/empty_dart_file_list_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_file_selection_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_pubspec_exception.dart';
import 'package:eagle_eye/model/exceptions/unreadable_file_exception.dart';
import 'package:test/test.dart';

import '../support/file_permissions.dart';

void main() {
  group('FileHelper.toCanonicalPath', () {
    late FileHelper fileHelper;

    setUp(() {
      fileHelper = FileHelper();
    });

    test('converts Windows separators to forward slashes', () {
      expect(
        fileHelper.toCanonicalPath(r'lib\domain\user.dart'),
        'lib/domain/user.dart',
      );
    });

    test('accepts mixed separators', () {
      expect(
        fileHelper.toCanonicalPath(r'lib\domain/user.dart'),
        'lib/domain/user.dart',
      );
    });

    test('collapses repeated, current and parent segments', () {
      expect(
        fileHelper.toCanonicalPath('lib//domain/./user.dart'),
        'lib/domain/user.dart',
      );
      expect(
        fileHelper.toCanonicalPath('lib/domain/../data/user.dart'),
        'lib/data/user.dart',
      );
    });

    test('leaves posix paths unchanged', () {
      expect(
        fileHelper.toCanonicalPath('lib/domain/user.dart'),
        'lib/domain/user.dart',
      );
    });
  });

  group('FileHelper.allDartFiles', () {
    late FileHelper fileHelper;
    late Directory directory;

    setUp(() {
      fileHelper = FileHelper();
      directory = Directory.systemTemp.createTempSync('eagle_eye_files');
    });

    tearDown(() {
      directory.deleteSync(recursive: true);
    });

    test('returns every Dart file recursively', () {
      Directory('${directory.path}/nested').createSync();
      File('${directory.path}/root.dart').writeAsStringSync('');
      File('${directory.path}/nested/child.dart').writeAsStringSync('');
      File('${directory.path}/notes.txt').writeAsStringSync('');

      final files = fileHelper.allDartFiles(directory);

      expect(files, hasLength(2));
      expect(
        files.map((file) => file.uri.pathSegments.last),
        containsAll(['root.dart', 'child.dart']),
      );
    });

    test('throws when no Dart files exist', () {
      File('${directory.path}/notes.txt').writeAsStringSync('');

      expect(
        () => fileHelper.allDartFiles(directory),
        throwsA(isA<EmptyDartFileListException>()),
      );
    });
  });

  group('FileHelper.selectDartFiles', () {
    late FileHelper fileHelper;
    late Directory directory;
    late File first;
    late File second;
    late File third;

    setUp(() {
      fileHelper = FileHelper();
      directory = Directory.systemTemp.createTempSync('eagle_eye_selection');
      first = File('${directory.path}/first.dart')..writeAsStringSync('');
      second = File('${directory.path}/second.dart')..writeAsStringSync('');
      third = File('${directory.path}/third.dart')..writeAsStringSync('');
    });

    tearDown(() {
      directory.deleteSync(recursive: true);
    });

    test('selects requested files preserving their order', () {
      final selected = fileHelper.selectDartFiles(
        availableFiles: [first.path, second.path, third.path],
        requestedFiles: [third.path, first.path],
      );

      expect(selected, [
        fileHelper.toCanonicalPath(third.path),
        fileHelper.toCanonicalPath(first.path),
      ]);
    });

    test('selects a Windows-style spelling of an available file', () {
      final windowsSpelling = first.path.replaceAll('/', r'\');

      final selected = fileHelper.selectDartFiles(
        availableFiles: [first.path, second.path],
        requestedFiles: [windowsSpelling],
      );

      expect(selected, [fileHelper.toCanonicalPath(first.path)]);
      expect(selected.single.contains(r'\'), isFalse);
    });

    test('reports the canonical form of an invalid Windows-style path', () {
      final missing = File('${directory.path}/missing.dart');
      final windowsSpelling = missing.path.replaceAll('/', r'\');

      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [windowsSpelling],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            allOf(contains('/missing.dart'), isNot(contains(r'\'))),
          ),
        ),
      );
    });

    test('rejects a UNC path with an explicit message', () {
      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [r'\\server\share\lib\first.dart'],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            allOf(
              contains('UNC or extended-length'),
              contains(r'\\server\share'),
            ),
          ),
        ),
      );
    });

    test('rejects an extended-length Windows path', () {
      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [r'\\?\C:\proj\lib\first.dart'],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            contains('extended-length'),
          ),
        ),
      );
    });

    test('removes duplicate requests', () {
      final selected = fileHelper.selectDartFiles(
        availableFiles: [first.path, second.path],
        requestedFiles: [first.path, first.path, second.path],
      );

      expect(selected, [
        fileHelper.toCanonicalPath(first.path),
        fileHelper.toCanonicalPath(second.path),
      ]);
    });

    test('returns every available file when nothing is requested', () {
      final selected = fileHelper.selectDartFiles(
        availableFiles: [first.path, second.path],
        requestedFiles: const [],
      );

      expect(selected, [
        fileHelper.toCanonicalPath(first.path),
        fileHelper.toCanonicalPath(second.path),
      ]);
    });

    test('throws when a requested file does not exist', () {
      final missing = File('${directory.path}/missing.dart');

      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [missing.path],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            contains('does not exist'),
          ),
        ),
      );
    });

    test('throws when a requested path is not a Dart file', () {
      final notes = File('${directory.path}/notes.txt')
        ..writeAsStringSync('');

      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [notes.path],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            contains('is not a Dart (.dart) file'),
          ),
        ),
      );
    });

    test('throws when a requested file is outside the available list', () {
      final outside = File('${directory.path}/outside.dart')
        ..writeAsStringSync('');

      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [outside.path],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            contains('is outside lib/'),
          ),
        ),
      );
    });

    test('reports every invalid path at once', () {
      final missing = File('${directory.path}/missing.dart');
      final notes = File('${directory.path}/notes.txt')
        ..writeAsStringSync('');

      expect(
        () => fileHelper.selectDartFiles(
          availableFiles: [first.path],
          requestedFiles: [missing.path, notes.path],
        ),
        throwsA(
          isA<InvalidFileSelectionException>().having(
            (exception) => exception.message,
            'message',
            allOf(contains('missing.dart'), contains('notes.txt')),
          ),
        ),
      );
    });
  });

  group('FileHelper.getApplicationName', () {
    late FileHelper fileHelper;
    late Directory directory;

    setUp(() {
      fileHelper = FileHelper();
      directory = Directory.systemTemp.createTempSync('eagle_eye_pubspec');
    });

    tearDown(() {
      directory.deleteSync(recursive: true);
    });

    String writePubspec(String content) {
      final file = File('${directory.path}/pubspec.yaml')
        ..writeAsStringSync(content);
      return file.path;
    }

    test('returns the name declared in pubspec.yaml', () {
      final path = writePubspec('name: my_app\n');

      expect(fileHelper.getApplicationName(pubspecPath: path), 'my_app');
    });

    test('returns a quoted name', () {
      final path = writePubspec("name: 'my_app'\n");

      expect(fileHelper.getApplicationName(pubspecPath: path), 'my_app');
    });

    test('trims surrounding whitespace from the name', () {
      final path = writePubspec('name: " my_app "\n');

      expect(fileHelper.getApplicationName(pubspecPath: path), 'my_app');
    });

    test('reports a missing pubspec.yaml', () {
      expect(
        () => fileHelper.getApplicationName(
          pubspecPath: '${directory.path}/missing/pubspec.yaml',
        ),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('reports an empty pubspec.yaml', () {
      final path = writePubspec('');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('reports a pubspec without a name', () {
      final path = writePubspec('description: no name here\n');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('reports a null name', () {
      final path = writePubspec('name:\n');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('reports a name that is not a string', () {
      final path = writePubspec('name: 123\n');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('reports a blank name', () {
      final path = writePubspec('name: "   "\n');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('reports a pubspec that is not a YAML map', () {
      final path = writePubspec('- first\n- second\n');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(isA<ApplicationNameNotFoundException>()),
      );
    });

    test('is an EagleEyeException so the launcher reports it', () {
      final exception = ApplicationNameNotFoundException();

      expect(exception, isA<EagleEyeException>());
      expect(exception.message, contains('name of your app'));
      expect(exception.message, contains('pubspec.yaml'));
    });

    test('reports invalid YAML as a friendly pubspec error', () {
      final path = writePubspec('name: [unclosed\n');

      expect(
        () => fileHelper.getApplicationName(pubspecPath: path),
        throwsA(
          isA<InvalidPubspecException>()
              .having((e) => e.path, 'path', path)
              .having((e) => e.message, 'message', contains(path))
              .having(
                (e) => e.details,
                'details',
                contains('Error on line'),
              )
              .having(
                (e) => e.message,
                'message',
                contains('Fix the YAML syntax'),
              ),
        ),
      );
    });

    test(
      'reports an unreadable pubspec as an unreadable file',
      () {
        final path = writePubspec('name: my_app\n');
        final chmod = Process.runSync('chmod', ['000', path]);
        addTearDown(() => Process.runSync('chmod', ['644', path]));
        expect(chmod.exitCode, 0, reason: 'chmod must block reads');
        if (canRead(path)) {
          markTestSkipped('this process ignores file permissions');
          return;
        }

        expect(
          () => fileHelper.getApplicationName(pubspecPath: path),
          throwsA(isA<UnreadableFileException>()),
        );
      },
      skip: Platform.isWindows ? 'chmod is not available on Windows' : false,
    );
  });

  group('FileHelper.getAndCheckIfConfigFileExists', () {
    late FileHelper fileHelper;
    late Directory directory;

    setUp(() {
      fileHelper = FileHelper();
      directory = Directory.systemTemp.createTempSync('eagle_eye_config');
    });

    tearDown(() {
      directory.deleteSync(recursive: true);
    });

    test('returns the configuration file content', () async {
      final path = '${directory.path}/eagle_eye_config.json';
      File(path).writeAsStringSync('[]');

      expect(await fileHelper.getAndCheckIfConfigFileExists(path), '[]');
    });

    test('reports a missing configuration file', () async {
      final path = '${directory.path}/missing.json';

      await expectLater(
        fileHelper.getAndCheckIfConfigFileExists(path),
        throwsA(isA<ConfigFileNotFoundException>()),
      );
    });

    test(
      'reports an unreadable configuration file',
      () async {
        final path = '${directory.path}/eagle_eye_config.json';
        File(path).writeAsStringSync('[]');
        final chmod = Process.runSync('chmod', ['000', path]);
        addTearDown(() => Process.runSync('chmod', ['644', path]));
        expect(chmod.exitCode, 0, reason: 'chmod must block reads');
        if (canRead(path)) {
          markTestSkipped('this process ignores file permissions');
          return;
        }

        await expectLater(
          fileHelper.getAndCheckIfConfigFileExists(path),
          throwsA(isA<UnreadableFileException>()),
        );
      },
      skip: Platform.isWindows ? 'chmod is not available on Windows' : false,
    );
  });
}
