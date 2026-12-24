import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/file_permissions.dart';

void main() {
  late Directory repositoryRoot;
  late Directory fixture;
  late String mainScript;
  late String packageConfig;

  setUpAll(() async {
    final libUri = await Isolate.resolvePackageUri(
      Uri.parse('package:eagle_eye/'),
    );
    repositoryRoot = Directory(p.dirname(libUri!.toFilePath()));
    mainScript = p.join(repositoryRoot.path, 'bin', 'main.dart');
    packageConfig = p.join(
      repositoryRoot.path,
      '.dart_tool',
      'package_config.json',
    );
    if (!File(mainScript).existsSync() ||
        !File(packageConfig).existsSync()) {
      fail('Expected the eagle_eye package root at ${repositoryRoot.path}');
    }
  });

  setUp(() {
    fixture = Directory.systemTemp.createTempSync('eagle_eye_cli');
  });

  tearDown(() {
    fixture.deleteSync(recursive: true);
  });

  void writeFixtureFile(String relativePath, String content) {
    final file = File(p.join(fixture.path, relativePath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  void writePubspec({String name = 'fixture_app'}) {
    writeFixtureFile('pubspec.yaml', 'name: $name\n');
  }

  void writeConfig() {
    writeFixtureFile(
      'eagle_eye_config.json',
      '[\n'
      '  {\n'
      '    "filePattern": "*/model/*",\n'
      '    "dependenciesAllowed": false,\n'
      '    "name": "models-no-imports"\n'
      '  }\n'
      ']\n',
    );
  }

  Future<ProcessResult> runCli({List<String> args = const []}) {
    return Process.run(
      Platform.resolvedExecutable,
      ['--packages=$packageConfig', mainScript, ...args],
      workingDirectory: fixture.path,
      environment: {'CI': 'true'},
    );
  }

  test('checks the imports parsed before a syntax error', () async {
    writePubspec();
    writeConfig();
    writeFixtureFile('lib/data/x.dart', 'class X {}\n');
    writeFixtureFile(
      'lib/model/broken.dart',
      "import 'package:fixture_app/data/x.dart';\n"
      'class {{{ oops\n',
    );

    final result = await runCli();

    expect(result.exitCode, 1);
    final stdout = result.stdout as String;
    expect(stdout, contains('syntax error(s)'));
    expect(stdout, contains("import 'package:fixture_app/data/x.dart'"));
    expect(stdout, isNot(contains('Unhandled exception')));
    expect(result.stderr as String, isNot(contains('Unhandled exception')));
  });

  test('warns about a syntax error without failing when rules pass', () async {
    writePubspec();
    writeConfig();
    writeFixtureFile('lib/model/broken.dart', 'class {{{ oops\n');

    final result = await runCli(args: ['--verbose']);

    expect(result.exitCode, 0);
    final stdout = result.stdout as String;
    expect(stdout, contains('syntax error(s)'));
    expect(stdout, contains('syntax error at'));
    expect(stdout, isNot(contains('run with --verbose for details')));
    expect(stdout, contains('Verification finished'));
    expect(stdout, isNot(contains('Unhandled exception')));
    expect(result.stderr as String, isNot(contains('Unhandled exception')));
  });

  test('reports invalid pubspec YAML without a stack trace', () async {
    writeFixtureFile('pubspec.yaml', 'name: [unclosed\n');
    writeConfig();
    writeFixtureFile('lib/model/a.dart', 'class A {}\n');

    final result = await runCli();

    expect(result.exitCode, 1);
    final stdout = result.stdout as String;
    expect(stdout, contains('Unable to read'));
    expect(stdout, contains('pubspec.yaml'));
    expect(stdout, contains('Fix the YAML syntax'));
    expect(stdout, isNot(contains('Unhandled exception')));
    expect(result.stderr as String, isNot(contains('Unhandled exception')));
  });

  test(
    'skips an unreadable source file and keeps analyzing the rest',
    () async {
      writePubspec();
      writeConfig();
      writeFixtureFile('lib/data/x.dart', 'class X {}\n');
      writeFixtureFile(
        'lib/model/violating.dart',
        "import 'package:fixture_app/data/x.dart';\n",
      );
      final blocked = File(
        p.join(fixture.path, 'lib', 'model', 'blocked.dart'),
      )..writeAsStringSync("import 'package:fixture_app/data/x.dart';\n");
      final chmod = Process.runSync('chmod', ['000', blocked.path]);
      addTearDown(() => Process.runSync('chmod', ['644', blocked.path]));
      expect(chmod.exitCode, 0, reason: 'chmod must block reads');
      if (canRead(blocked.path)) {
        markTestSkipped('this process ignores file permissions');
        return;
      }

      final result = await runCli(args: ['--verbose']);

      expect(result.exitCode, 1);
      final stdout = result.stdout as String;
      expect(stdout, contains('Skipping lib/model/blocked.dart'));
      expect(stdout, contains('lib/model/violating.dart'));
      expect(stdout, contains('skipped: '));
      expect(stdout, isNot(contains('skipped: ❌')));
      expect(stdout, isNot(contains('Unhandled exception')));
      expect(result.stderr as String, isNot(contains('Unhandled exception')));
    },
    skip: Platform.isWindows ? 'chmod is not available on Windows' : false,
  );

  test(
    'reports an unexpected I/O failure without a stack trace',
    () async {
      writePubspec();
      writeConfig();
      writeFixtureFile('lib/model/a.dart', 'class A {}\n');
      final blocked = Directory(p.join(fixture.path, 'lib', 'blocked'))
        ..createSync();
      File(p.join(blocked.path, 'hidden.dart')).writeAsStringSync('');
      final chmod = Process.runSync('chmod', ['000', blocked.path]);
      addTearDown(() => Process.runSync('chmod', ['755', blocked.path]));
      expect(chmod.exitCode, 0, reason: 'chmod must block reads');
      if (canRead(blocked.path)) {
        markTestSkipped('this process ignores file permissions');
        return;
      }

      final result = await runCli();

      expect(result.exitCode, 1);
      final stdout = result.stdout as String;
      expect(stdout, contains('EagleEye could not finish the analysis'));
      expect(stdout, contains('--verbose'));
      expect(stdout, isNot(contains('Unhandled exception')));
      expect(result.stderr as String, isNot(contains('Unhandled exception')));
      expect(result.stderr as String, isNot(contains('#0')));
    },
    skip: Platform.isWindows ? 'chmod is not available on Windows' : false,
  );

  test(
    'reports an unexpected I/O failure with a stack trace when verbose',
    () async {
      writePubspec();
      writeConfig();
      writeFixtureFile('lib/model/a.dart', 'class A {}\n');
      final blocked = Directory(p.join(fixture.path, 'lib', 'blocked'))
        ..createSync();
      File(p.join(blocked.path, 'hidden.dart')).writeAsStringSync('');
      final chmod = Process.runSync('chmod', ['000', blocked.path]);
      addTearDown(() => Process.runSync('chmod', ['755', blocked.path]));
      expect(chmod.exitCode, 0, reason: 'chmod must block reads');
      if (canRead(blocked.path)) {
        markTestSkipped('this process ignores file permissions');
        return;
      }

      final result = await runCli(args: ['--verbose']);

      expect(result.exitCode, 1);
      final stdout = result.stdout as String;
      expect(stdout, contains('EagleEye could not finish the analysis'));
      expect(stdout, contains('#0'));
      expect(result.stderr as String, isNot(contains('Unhandled exception')));
    },
    skip: Platform.isWindows ? 'chmod is not available on Windows' : false,
  );

  test('treats an empty exclusive list as no constraint', () async {
    writePubspec();
    writeFixtureFile(
      'eagle_eye_config.json',
      '[\n'
      '  {\n'
      '    "filePattern": "*/model/*",\n'
      '    "exclusiveDependencies": [],\n'
      '    "name": "models-no-constraint"\n'
      '  }\n'
      ']\n',
    );
    writeFixtureFile('lib/data/x.dart', 'class X {}\n');
    writeFixtureFile(
      'lib/model/a.dart',
      "import 'package:fixture_app/data/x.dart';\n"
      'class A {}\n',
    );

    final result = await runCli();

    expect(result.exitCode, 0);
    final stdout = result.stdout as String;
    expect(stdout, contains('Verification finished'));
    expect(stdout, isNot(contains('should depend only on')));
    expect(result.stderr as String, isNot(contains('Unhandled exception')));
  });

  test('reports forbidden exports and conditional import URIs', () async {
    writePubspec();
    writeFixtureFile(
      'eagle_eye_config.json',
      '[\n'
      '  {\n'
      '    "filePattern": "lib/domain/*",\n'
      '    "forbiddenDependencies": ["data/*"],\n'
      '    "name": "domain-no-data"\n'
      '  }\n'
      ']\n',
    );
    writeFixtureFile('lib/data/repo.dart', 'class Repo {}\n');
    writeFixtureFile('lib/domain/stub.dart', 'class Stub {}\n');
    writeFixtureFile(
      'lib/domain/index.dart',
      "export 'package:fixture_app/data/repo.dart';\n",
    );
    writeFixtureFile(
      'lib/domain/use_case.dart',
      "import 'stub.dart' if (dart.library.io) "
      "'package:fixture_app/data/repo.dart';\n",
    );

    final result = await runCli();

    expect(result.exitCode, 1);
    final stdout = result.stdout as String;
    expect(stdout, contains('lib/domain/index.dart'));
    expect(stdout, contains("export 'package:fixture_app/data/repo.dart';"));
    expect(stdout, contains("import 'package:fixture_app/data/repo.dart';"));
    expect(
      stdout,
      contains('✗ Verification failed: 2 errors in 2 files'),
    );
    expect(result.stderr as String, isNot(contains('Unhandled exception')));
  });

  test(
    'reports disallowed instantiations outside instantiationAllowedFiles',
    () async {
      writePubspec();
      writeFixtureFile(
        'eagle_eye_config.json',
        '[\n'
        '  {\n'
        '    "filePattern": "*_viewmodel.dart",\n'
        '    "forbiddenDependencies": ["*_screen.dart"],\n'
        '    "name": "viewmodel-no-screen"\n'
        '  },\n'
        '  {\n'
        '    "instantiationAllowedFiles": ["*dependency_injection.dart"],\n'
        '    "allowedInstantiations": ["Duration"],\n'
        '    "name": "di-only"\n'
        '  }\n'
        ']\n',
      );
      writeFixtureFile(
        'lib/di/dependency_injection.dart',
        'class ApiClient {}\n'
        'ApiClient buildApi() => ApiClient();\n',
      );
      writeFixtureFile(
        'lib/ui/home_viewmodel.dart',
        "import 'package:fixture_app/di/dependency_injection.dart';\n"
        'class HomeViewModel {\n'
        '  void init() {\n'
        '    final api = ApiClient();\n'
        '    const timeout = Duration(seconds: 1);\n'
        '    final delay = Duration(seconds: 2);\n'
        '  }\n'
        '}\n',
      );

      final result = await runCli();

      expect(result.exitCode, 1);
      final stdout = result.stdout as String;
      expect(stdout, contains('lib/ui/home_viewmodel.dart'));
      expect(stdout, contains('disallowed-instantiation: "di-only"'));
      expect(stdout, contains('4:17: ApiClient()'));
      expect(stdout, isNot(contains('dependency_injection.dart')));
      expect(stdout, isNot(contains('Duration')));
      expect(
        stdout,
        contains('✗ Verification failed: 1 errors in 1 files'),
      );
      expect(result.stderr as String, isNot(contains('Unhandled exception')));
    },
  );
}
