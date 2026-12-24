## Unreleased

- Add `instantiationAllowedFiles` (with optional `allowedInstantiations` and optional `filePattern`) to enforce constructor injection by forbidding non-`const` PascalCase constructor calls outside composition-root files. Instantiation rules can coexist with directive rules on the same files, and violations render as `disallowed-instantiation`.

## 2.2.0

- Check `export` directives and every conditional URI. Re-exporting a library is a dependency, so a forbidden or non-exclusive `export` is now reported with the `export` keyword (a `dependenciesAllowed: false` export renders as `no-dependencies-allowed`). Each URI of an `import`/`export ... if (condition)` directive is evaluated too, not only the default one, so a dependency hidden behind a configuration can no longer pass. This may surface previously hidden violations in existing projects, which is intended. `part`/`part of` remain out of scope for dependency rules.
- Give empty dependency lists one meaning: an empty `forbiddenDependencies` or `exclusiveDependencies` list constrains nothing and behaves exactly like omitting the key, and `--verbose` names each ignored list. Previously `exclusiveDependencies: []` failed every internal import, while an empty `forbiddenDependencies` silently made EagleEye skip a non-empty `exclusiveDependencies` in the same rule, even though validation accepted both. Use `dependenciesAllowed: false` to forbid every import.
- Apply dependency rules to relative imports. Import URIs are now resolved against the analyzed file instead of being filtered by an app-name substring: relative imports that resolve into `lib/` are checked exactly like `package:<app>/...` imports, so a project using relative imports can no longer pass silently. Violations keep the URI as written, while matching and verbose output use the canonical `lib/` path. Dependency patterns are tested against the canonical path and its `package:<app>/...` form, so path-style patterns (`data/*`, `*/data/*`, `lib/data/*`) and package-style patterns keep working. Internal detection now uses the exact `package:<app>/` prefix, so lookalike package names such as `shop_ui`, `workshop` or `myshop` are no longer treated as internal.
- Report configuration key errors with the rule number and name. Deprecated v1 keys keep the migration guidance, while unknown keys now name the offending key, suggest the closest valid key ("Did you mean ...?"), or list the valid keys when nothing is close enough. A near miss of a deprecated v1 key points at the key and the snippet that replaces it, and the migration table is rendered from the deprecated-key catalogue. Both errors still stop the run with exit code 1 and no stack trace.
- Report a friendly error instead of crashing when `pubspec.yaml` has no usable name. The file must be a YAML map whose `name` is a non-blank string, and a missing, empty, non-map, non-string or blank name now stops the run with `❌ Unable to detect the name of your app` and exit code 1.
- `ApplicationNameNotFoundException` now extends `EagleEyeException`, so the launcher prints it instead of letting it escape as an uncaught exception. The application name is trimmed before internal-import detection, so a blank or whitespace-padded name no longer silently matches nothing. A `pubspec.yaml` that is not valid YAML is reported as `❌ Unable to read pubspec.yaml` with the parser location and exit code 1, instead of a raw `YamlException` stack trace.
- Handle syntax errors and I/O failures without a raw stack trace. `DartSourceLoader.load` now returns `LoadedDartSource` (the compilation unit plus the parser diagnostics) and parses best-effort: imports that appear before the first syntax error are still checked, and the CLI prints one warning per affected file instead of an analyzer stack trace. Every parser diagnostic is listed under `--verbose`. Unreadable source files are reported and skipped so the rest of `lib/` is still analyzed, and neither case changes the exit code by itself. Unreadable configuration or `pubspec.yaml` files stop the run with a friendly error, and an unexpected exception now prints a single actionable message plus a `--verbose` hint while programming `Error`s stay uncaught.
- Fix path matching on Windows: discovered and user-supplied paths are normalized to `/` before rule matching, so patterns written with forward slashes match on every platform. Output always uses a single separator.
- Reject a `filePattern` that contains a backslash with an explicit validation error. Paths are matched with forward slashes, so a Windows-style pattern would match nothing after the normalization fix; rewrite such patterns to use `/` (for example `lib/domain/*`).

## 2.1.0

- Add `--config` (`-c`) to load the EagleEye configuration from a custom path. When the flag is omitted, EagleEye keeps loading `eagle_eye_config.json` from the current directory. This is a backward-compatible feature release (minor version).

## 2.0.6

- Internal refactor: move JSON mapping, configuration keys, and Dart source loading into `lib/data/`. `EagleEyeConfigItem` is now a pure model with no `fromJson` factory, and `EagleEyeRepository` returns Dart file paths instead of `File` objects. `FileHelper` no longer references `util/logger_helper.dart`.
- Add a configuration validation step before analysis. EagleEye now rejects malformed rules and configurations where more than one rule matches the same file, instead of silently applying the first match.
- Add a `--verbose` (`-v`) flag that prints every configuration, file, import, and pattern check performed by EagleEye. Add `--help` (`-h`) for usage information.
- Add support for analyzing specific files by passing positional paths to the CLI (for example, `dart run eagle_eye:main lib/a.dart lib/b.dart`). When no paths are provided, EagleEye keeps scanning every Dart file under `lib/`.

## 2.0.5

- Fix Exclusive Dependencies Rule to depend only on certain files. An import is allowed when it matches **any** of the listed patterns, and a file that imports nothing is also allowed.

## 2.0.4

- Update Yaml dependency.

## 2.0.3

- Update error output to include more detailed information about the violations EagleEye detected in each file.

## 2.0.2

- Update Dart SDK constraint to ^3.8.0.
- Update analyzer dependency to ^8.4.1.
- Update test dependency to ^1.31.1.

## 2.0.1

- Update analyzer dependency.

## 2.0.0

- Update the configuration file structure by renaming JSON keys to improve readability. Breaking changes: renamed doNotWithPatterns to forbiddenDependencies, justWithPatterns to exclusiveDependencies, and noDependsEnabled to dependenciesAllowed.

## 1.0.5

- Add a warning message indicating that the keys will be renamed in the next major version

- Display a success message when Eagle Eye successfully checks the project

- Remove flutter dependency

## 1.0.4

- Remove a unnecessary README install.

## 1.0.3

- Try to update install tab renaming the package to install instead of installing.

## 1.0.2

- Add information about how to install the cli.

## 1.0.1

- Add information about how to use the tool.

## 1.0.0

- Documentation + README.md updates.

## 0.0.2

- Add CodandoTV to the README.md description.

## 0.0.1

- Stable version milestone.
