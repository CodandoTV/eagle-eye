import 'dart:io';

import 'package:eagle_eye/data/dart_source_loader.dart';
import 'package:eagle_eye/data/eagle_eye_repository.dart';
import 'package:eagle_eye/model/eagle_eye_config.dart';
import 'package:eagle_eye/model/eagle_eye_config_item.dart';
import 'package:eagle_eye/model/exceptions/eagle_eye_exception.dart';
import 'package:eagle_eye/model/exceptions/unreadable_file_exception.dart';
import 'package:eagle_eye/model/violation.dart';
import 'package:eagle_eye/service_locator.dart';
import 'package:eagle_eye/util/check_reporter.dart';
import 'package:eagle_eye/util/cli_options.dart';
import 'package:eagle_eye/util/logger_helper.dart';

/// The main launcher for Eagle Eye architecture validation.
///
/// [EagleEyeLauncher] coordinates the analysis of a Dart project using
/// the Eagle Eye tool. It performs the following steps:
/// 1. Parses the command-line arguments.
/// 2. Loads the configuration file (`eagle_eye_config.json`) via
/// [EagleEyeRepository].
/// 3. Collects all Dart files in the `lib/` folder.
/// 4. Determines the application name from `pubspec.yaml`.
/// 5. Validates the configuration with [EagleEyeConfigValidator], rejecting
/// invalid rules and files matched by more than one rule.
/// 6. Uses [EagleEyeMatcher] to find which rules apply to each file.
/// 7. Uses [EagleEyeVisitor] to analyze directives and collect violations.
/// 8. Logs errors using [LoggerHelper] and exits with a non-zero code if
/// violations exist.
class EagleEyeLauncher {
  final ServiceLocator _locator;

  /// Creates a new [EagleEyeLauncher].
  ///
  /// When [serviceLocator] is omitted, a default [ServiceLocator] is used.
  EagleEyeLauncher({ServiceLocator? serviceLocator})
    : _locator = serviceLocator ?? ServiceLocator();

  /// Launches the Eagle Eye analysis on the current Dart project.
  ///
  /// Accepts the raw command-line [args]. Pass `--verbose` (or `-v`) to print
  /// every configuration, file, directive, and pattern check performed.
  ///
  /// This method:
  /// - Loads the configuration file and Dart source files.
  /// - Validates internal imports and exports against the rules in the
  /// configuration.
  /// - Collects all errors and prints them to the console.
  /// - Exits the process with a non-zero code if violations are found or
  /// critical files are missing.
  Future<void> launchEagleEye({List<String> args = const []}) async {
    late final CliOptions options;
    try {
      options = _locator.parseCliOptions(args);
    } on FormatException catch (e) {
      LoggerHelper.printError(e.message);
      exit(1);
    }

    if (options.showHelp) {
      print(options.usage);
      return;
    }

    final CheckReporter? onCheck = options.verbose
        ? LoggerHelper.printVerbose
        : null;

    final String configPath =
        options.configPath ?? EagleEyeRepositoryImpl.configFileName;

    try {
      EagleEyeConfig configFile = await _locator.repository
          .getAndCheckIfConfigFileExists(configPath: configPath);

      final List<String> dartPaths = options.files.isEmpty
          ? _locator.repository.allDartPaths()
          : _locator.repository.dartPathsFor(options.files);

      String applicationName = _locator.repository.getApplicationName();

      onCheck?.call(
        'Loaded ${configFile.items.length} rule(s) from $configPath',
      );
      onCheck?.call('Application name: $applicationName');
      if (options.files.isEmpty) {
        onCheck?.call('Found ${dartPaths.length} Dart file(s) in lib/');
      } else {
        onCheck?.call('Checking ${dartPaths.length} selected file(s)');
      }

      _locator
          .createConfigValidator(onCheck: onCheck)
          .validate(config: configFile, filePaths: dartPaths);

      final matcher = _locator.createMatcher(
        config: configFile,
        onCheck: onCheck,
      );

      List<Violation> errors = [];
      var skippedFiles = 0;
      var filesWithSyntaxErrors = 0;

      for (final path in dartPaths) {
        onCheck?.call('Checking $path');

        final LoadedDartSource source;
        try {
          source = _locator.dartSourceLoader.load(path);
        } on UnreadableFileException catch (e) {
          skippedFiles++;
          LoggerHelper.printWarning(
            'Skipping ${e.path}: ${e.reason}. '
            'EagleEye could not analyze this file.',
          );
          onCheck?.call('  skipped: ${e.reason}');
          continue;
        }

        if (source.hasSyntaxErrors) {
          filesWithSyntaxErrors++;
          _reportSyntaxErrors(source, path, onCheck);
        }

        final unit = source.unit;
        EagleEyeConfigItem? eagleEyeItem = matcher.find(path);
        final instantiationRules = matcher.findInstantiationRules(path);
        if (eagleEyeItem != null || instantiationRules.isNotEmpty) {
          final visitor = _locator.createVisitor(
            configItem: eagleEyeItem,
            instantiationRules: instantiationRules,
            filePath: path,
            applicationName: applicationName,
            unit: unit,
            errorCallback: (error) => errors.add(error),
            onCheck: onCheck,
          );
          unit.visitChildren(visitor);
        } else {
          onCheck?.call('  no rule matched; skipping file');
        }
      }

      onCheck?.call(
        'Checked ${dartPaths.length} file(s); '
        '${errors.length} violation(s) found',
      );
      if (skippedFiles > 0) {
        onCheck?.call('Skipped $skippedFiles unreadable file(s)');
      }
      if (filesWithSyntaxErrors > 0) {
        onCheck?.call(
          '$filesWithSyntaxErrors file(s) had syntax errors and were '
          'analyzed partially',
        );
      }

      if (errors.isNotEmpty) {
        final output = _locator.outputRenderer.format(errors);
        print(output);
      }

      if (errors.isEmpty) {
        LoggerHelper.printSuccess('Verification finished');
      } else {
        exit(1);
      }
    } on EagleEyeException catch (e) {
      LoggerHelper.printError(e.message);
      exit(1);
    } on Exception catch (e, stackTrace) {
      LoggerHelper.printError(
        '❌ EagleEye could not finish the analysis: $e\n\n'
        'Run with --verbose to see the full stack trace.',
      );
      if (options.verbose) {
        print(stackTrace);
      }
      exit(1);
    }
  }

  /// Prints one warning for a file with syntax errors and, when [onCheck] is
  /// available, the details of every diagnostic.
  ///
  /// The directives before the first error are still analyzed, so the warning
  /// names the first error location. Diagnostics that precede a directive
  /// hide it from the analysis; the message states that the file was only
  /// analyzed partially.
  void _reportSyntaxErrors(
    LoadedDartSource source,
    String path,
    CheckReporter? onCheck,
  ) {
    final diagnostics = [...source.syntaxErrors]
      ..sort((a, b) => a.offset.compareTo(b.offset));
    final firstLocation = source.unit.lineInfo.getLocation(
      diagnostics.first.offset,
    );
    final verboseHint = onCheck == null
        ? '; run with --verbose for details'
        : '';
    LoggerHelper.printWarning(
      '$path has ${diagnostics.length} syntax error(s). '
      'EagleEye analyzed the imports it could parse. '
      'First error at line ${firstLocation.lineNumber}$verboseHint.',
    );

    if (onCheck == null) {
      return;
    }
    for (final diagnostic in diagnostics) {
      final location = source.unit.lineInfo.getLocation(diagnostic.offset);
      onCheck(
        '  syntax error at ${location.lineNumber}:'
        '${location.columnNumber}: ${diagnostic.message}',
      );
    }
  }
}
