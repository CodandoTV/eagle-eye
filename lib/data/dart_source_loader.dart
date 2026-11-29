import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:eagle_eye/model/exceptions/unreadable_file_exception.dart';

/// The outcome of loading a Dart source file.
///
/// [unit] contains every directive the parser could recover. When the file has
/// syntax errors, [syntaxErrors] describes them, and directives that appear
/// after the first error are not part of [unit].
class LoadedDartSource {
  /// The compilation unit produced by the parser.
  final CompilationUnit unit;

  /// The syntax diagnostics reported while parsing the file.
  ///
  /// The list is empty when the file is syntactically valid.
  final List<Diagnostic> syntaxErrors;

  /// Creates a [LoadedDartSource] with the given [unit] and [syntaxErrors].
  const LoadedDartSource({
    required this.unit,
    required this.syntaxErrors,
  });

  /// Whether the parser reported at least one syntax error.
  bool get hasSyntaxErrors => syntaxErrors.isNotEmpty;
}

/// Loads Dart source files from disk and parses them into ASTs.
///
/// This is a data-layer concern: it owns reading source files and turning
/// them into [CompilationUnit] values for the analyzer.
class DartSourceLoader {
  /// Parses the Dart file at [path] into a [LoadedDartSource].
  ///
  /// Parsing is best-effort: syntax errors are returned in
  /// [LoadedDartSource.syntaxErrors] instead of being thrown, so the unit
  /// keeps every directive that appears before the first error.
  ///
  /// Throws an [UnreadableFileException] when the file cannot be read.
  LoadedDartSource load(String path) {
    final String content;
    try {
      content = File(path).readAsStringSync();
    } on FileSystemException catch (e) {
      throw UnreadableFileException(path, e.osError?.message ?? e.message);
    }

    final ParseStringResult result = parseString(
      content: content,
      path: path,
      featureSet: FeatureSet.latestLanguageVersion(),
      throwIfDiagnostics: false,
    );

    return LoadedDartSource(unit: result.unit, syntaxErrors: result.errors);
  }
}
