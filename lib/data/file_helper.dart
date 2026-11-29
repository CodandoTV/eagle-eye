import 'dart:io';
import 'package:eagle_eye/model/exceptions/application_name_not_found_exception.dart';
import 'package:eagle_eye/model/exceptions/config_file_not_found_exception.dart';
import 'package:eagle_eye/model/exceptions/empty_dart_file_list_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_file_selection_exception.dart';
import 'package:eagle_eye/model/exceptions/invalid_pubspec_exception.dart';
import 'package:eagle_eye/model/exceptions/library_folder_not_found_exception.dart';
import 'package:eagle_eye/model/exceptions/unreadable_file_exception.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Provides utility methods for interacting with project files and directories.
///
/// The [FileHelper] class is responsible for file system operations used by
/// the Eagle Eye tool, such as:
/// - Checking if the configuration file exists and reading its content.
/// - Verifying and retrieving the `lib/` directory.
/// - Listing all `.dart` source files in the project.
/// - Extracting the application name from the `pubspec.yaml` file.
class FileHelper {
  // Checks if the specified configuration file exists and reads its contents.
  ///
  /// Throws a [ConfigFileNotFoundException] if the file does not exist.
  ///
  /// Returns the file content as a [String].
  Future<String> getAndCheckIfConfigFileExists(String configFile) async {
    final file = File(configFile);
    if (!file.existsSync()) {
      throw ConfigFileNotFoundException(configFile);
    }
    try {
      return await file.readAsString();
    } on FileSystemException catch (e) {
      throw UnreadableFileException(
        configFile,
        e.osError?.message ?? e.message,
      );
    }
  }

  /// Ensures the specified [libsFolderName] directory exists and returns it.
  ///
  /// Throws a [LibraryFolderNotFoundException] if the directory does not
  /// exist.
  ///
  /// Returns the [Directory] representing the `lib/` folder.
  Directory getAndCheckIfLibsDirectoryExists(String libsFolderName) {
    final projectDirectory = Directory(libsFolderName);

    if (!projectDirectory.existsSync()) {
      throw LibraryFolderNotFoundException();
    }
    return projectDirectory;
  }

  /// Returns a list of all `.dart` files found recursively in the given
  /// [directory].
  ///
  /// Return only includes files that end with the `.dart` extension
  /// Throw an [EmptyDartFileListException] if there is no dart file available.
  ///
  /// Each [File] keeps the OS-native spelling of its path. Use
  /// [toCanonicalPath] to obtain the form used for rule matching.
  List<File> allDartFiles(Directory directory) {
    final dartFiles = directory
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    if (dartFiles.isEmpty) {
      throw EmptyDartFileListException();
    } else {
      return dartFiles.toList();
    }
  }

  /// Returns [path] in EagleEye's canonical form.
  ///
  /// Both `\` and `/` are treated as separators, so a path discovered on
  /// Windows (`lib\domain\x.dart`) and one discovered on POSIX
  /// (`lib/domain/x.dart`) become the same string on every platform.
  /// Repeated separators, `.` and `..` segments are collapsed, and the
  /// result always uses `/`.
  String toCanonicalPath(String path) {
    return p.posix.normalize(path.replaceAll(r'\', '/'));
  }

  /// Selects the Dart [requestedFiles] that belong to [availableFiles].
  ///
  /// [availableFiles] contains every Dart file discovered under `lib/`.
  /// Paths may be absolute or relative and are canonicalized with
  /// [toCanonicalPath] before comparison, so the Windows and POSIX spellings
  /// of the same file are treated as equal. Duplicates are removed while
  /// preserving the order in which they were first requested.
  ///
  /// Returns the selected paths in canonical form, so callers never see a
  /// mixed `\`/`/` output.
  ///
  /// Throws an [InvalidFileSelectionException] when a requested path does not
  /// exist, is not a `.dart` file, is outside `lib/`, or uses a Windows UNC
  /// or extended-length root.
  List<String> selectDartFiles({
    required List<String> availableFiles,
    required List<String> requestedFiles,
  }) {
    if (requestedFiles.isEmpty) {
      return availableFiles.map(toCanonicalPath).toList();
    }

    final byNormalizedPath = <String, String>{};
    for (final filePath in availableFiles) {
      final canonicalPath = toCanonicalPath(filePath);
      byNormalizedPath[_normalizePath(canonicalPath)] = canonicalPath;
    }

    final problems = <String>[];
    final selected = <String>[];
    final seen = <String>{};

    for (final requestedPath in requestedFiles) {
      final canonicalPath = toCanonicalPath(requestedPath);
      final normalizedPath = _normalizePath(canonicalPath);
      if (!seen.add(normalizedPath)) {
        continue;
      }

      if (_hasUnsupportedWindowsRoot(requestedPath)) {
        problems.add(
          '$requestedPath uses a Windows UNC or extended-length root, '
          'which EagleEye does not support. Pass a path relative to the '
          'project root instead.',
        );
        continue;
      }

      if (!canonicalPath.endsWith('.dart')) {
        problems.add('$canonicalPath is not a Dart (.dart) file.');
        continue;
      }

      if (!File(canonicalPath).existsSync()) {
        problems.add('$canonicalPath does not exist.');
        continue;
      }

      final availablePath = byNormalizedPath[normalizedPath];
      if (availablePath == null) {
        problems.add('$canonicalPath is outside lib/.');
        continue;
      }

      selected.add(availablePath);
    }

    if (problems.isNotEmpty) {
      throw InvalidFileSelectionException(problems);
    }

    return selected;
  }

  /// Whether [path] starts with a Windows UNC, device, or extended-length
  /// root.
  ///
  /// The canonical form collapses the leading separator to a single `/`, so
  /// those roots cannot be kept without pointing at a different location.
  /// [selectDartFiles] rejects them instead of reporting a misleading
  /// "does not exist" error.
  bool _hasUnsupportedWindowsRoot(String path) {
    return path.startsWith(r'\\') || path.startsWith('//');
  }

  String _normalizePath(String path) {
    final absolutePath = File(path).absolute.uri.normalizePath().toFilePath();
    return toCanonicalPath(absolutePath);
  }

  /// Reads the `pubspec.yaml` file and returns the application’s name.
  ///
  /// The returned name is trimmed. Throws an
  /// [ApplicationNameNotFoundException] when the file is missing, does not
  /// contain a YAML map, has no `name` key, or the value is not a non-blank
  /// string.
  ///
  /// Throws an [InvalidPubspecException] when the file is not valid YAML.
  /// Throws an [UnreadableFileException] when the file cannot be read.
  /// [pubspecPath] defaults to the `pubspec.yaml` in the current directory.
  String getApplicationName({String pubspecPath = 'pubspec.yaml'}) {
    final pubspecFile = File(pubspecPath);
    if (!pubspecFile.existsSync()) {
      throw ApplicationNameNotFoundException();
    }

    final String content;
    try {
      content = pubspecFile.readAsStringSync();
    } on FileSystemException catch (e) {
      throw UnreadableFileException(
        pubspecPath,
        e.osError?.message ?? e.message,
      );
    }

    final dynamic yaml;
    try {
      yaml = loadYaml(content);
    } on YamlException catch (e) {
      throw InvalidPubspecException(pubspecPath, _yamlErrorDetails(e));
    }

    if (yaml is! YamlMap) {
      throw ApplicationNameNotFoundException();
    }

    final name = yaml['name'];
    if (name is! String || name.trim().isEmpty) {
      throw ApplicationNameNotFoundException();
    }

    return name.trim();
  }

  /// Describes a [YamlException] with its source location when available.
  String _yamlErrorDetails(YamlException exception) {
    final span = exception.span;
    if (span == null) {
      return exception.message;
    }
    final line = span.start.line + 1;
    final column = span.start.column + 1;
    return 'Error on line $line, column $column: ${exception.message}';
  }
}
