import 'package:path/path.dart' as p;

/// An import that resolves to a file inside the analyzed package's `lib/`.
///
/// A single target has two equivalent spellings: the canonical
/// [canonicalPath] used for matching and its [packageUri] form, so a
/// dependency pattern written in either style keeps working.
class ResolvedImport {
  /// Canonical path relative to the project root, such as
  /// `lib/data/repo.dart`.
  final String canonicalPath;

  /// Equivalent package import, such as `package:shop/data/repo.dart`.
  final String packageUri;

  /// Creates a resolved import from its two equivalent forms.
  const ResolvedImport({
    required this.canonicalPath,
    required this.packageUri,
  });
}

/// Resolves the raw URIs of a Dart file to EagleEye's internal forms.
///
/// An import is internal when it targets a file inside `lib/` of the analyzed
/// package, either through a `package:<applicationName>/...` URI or a relative
/// URI that resolves into `lib/`. Every other URI is external and is not
/// checked by dependency rules.
class ImportUriResolver {
  /// Creates a resolver for imports of [applicationName].
  const ImportUriResolver({required this.applicationName});

  /// The package name declared in `pubspec.yaml`.
  final String applicationName;

  /// Resolves [uri], written in [filePath], to its internal forms.
  ///
  /// [filePath] must be the project-root-relative canonical path of the file
  /// containing [uri], for example `lib/domain/use_case.dart`.
  ///
  /// Returns `null` when [uri] is external: a `dart:` URI, an import from
  /// another package, a URI with another scheme, or a relative URI that
  /// resolves outside `lib/`. A URI that names a directory instead of a file
  /// is not an importable target and is also `null`.
  ResolvedImport? resolve({required String filePath, required String uri}) {
    final parsed = Uri.tryParse(uri);
    if (parsed == null) {
      return null;
    }
    if (parsed.scheme == 'dart') {
      return null;
    }
    final path = _decodedPath(parsed);
    if (parsed.scheme == 'package') {
      return _fromPackagePath(path);
    }
    if (parsed.hasScheme) {
      return null;
    }
    return _fromRelativePath(filePath: filePath, reference: path);
  }

  /// Returns the percent-decoded path of [uri].
  ///
  /// [Uri.path] keeps percent-encoding, so a URI written with an escape, such
  /// as `my%20file.dart`, would otherwise canonicalize differently from the
  /// same file discovered on disk (`my file.dart`).
  String _decodedPath(Uri uri) => uri.pathSegments.join('/');

  ResolvedImport? _fromPackagePath(String path) {
    final prefix = '$applicationName/';
    if (!path.startsWith(prefix)) {
      return null;
    }
    return _fromLibPath('lib/${path.substring(prefix.length)}');
  }

  ResolvedImport? _fromRelativePath({
    required String filePath,
    required String reference,
  }) {
    if (reference.isEmpty || reference.startsWith('/')) {
      return null;
    }
    return _fromLibPath(p.posix.join(p.posix.dirname(filePath), reference));
  }

  ResolvedImport? _fromLibPath(String path) {
    if (path.endsWith('/')) {
      return null;
    }
    final canonicalPath = p.posix.normalize(path);
    if (!canonicalPath.startsWith('lib/')) {
      return null;
    }
    final relativePath = canonicalPath.substring('lib/'.length);
    return ResolvedImport(
      canonicalPath: canonicalPath,
      packageUri: 'package:$applicationName/$relativePath',
    );
  }
}
