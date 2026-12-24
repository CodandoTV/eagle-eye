# Getting Started

## Minimum Requirements

- **Dart SDK:** ^3.8.0

---

## 1. Detect your architecture

Read your `pubspec.yaml` to extract the app name and SDK constraint, then scan the `lib/` directory to identify your project's architecture pattern:

| Signal | Likely pattern |
|---|---|
| `lib/` has `data/`, `domain/`, `presentation/` | Clean Architecture |
| `lib/` has `data/`, `domain/`, `ui/` or `views/` | Clean Architecture (variant) |
| Files named `*viewmodel.dart`, `*screen.dart` | MVVM |
| Files named `*_cubit.dart`, `*_state.dart` | BLoC / Cubit |
| Files named `*_controller.dart` | GetX or Controller-based |
| Files named `*_provider.dart`, `*_notifier.dart` | Provider / Riverpod |
| Directories named by feature (e.g. `auth/`, `home/`) | Feature-based |
| `lib/` has `models/`, `repositories/`, `services/`, `utils/` | Layer-based |

---

## 2. Create `eagle_eye_config.json`

Create this file at the **project root** (same directory as `pubspec.yaml`). It is a JSON array of rule objects.

### Rule types

| Key | Type | Effect |
|---|---|---|
| `filePattern` | string | Wildcard pattern matching file paths. `*` becomes `.*` regex. Optional when `instantiationAllowedFiles` is set. |
| `dependenciesAllowed` | boolean | If `false`, matched files must have **zero** internal imports or exports. |
| `forbiddenDependencies` | string[] | Matched files **must not** import or export anything matching these patterns. |
| `exclusiveDependencies` | string[] | Matched files can **only** import or export things matching **any** of these patterns (or declare no dependency at all). |
| `instantiationAllowedFiles` | string[] | File patterns where non-`const` class instantiation is allowed (e.g. `*dependency_injection.dart`). All other matching files (or all files when `filePattern` is omitted) must receive dependencies via constructor. |
| `allowedInstantiations` | string[] | Optional type or constructor patterns (e.g. `Duration`, `DateTime.now`, `*Exception`) always allowed to be instantiated. |
| `name` | string | Optional human-readable name (shown in violation output). |

### Architecture-specific templates

Pick and adapt the template that matches your architecture.

#### Clean Architecture (`data/`, `domain/`, `presentation/`)

```json
[
  {
    "filePattern": "*/domain/model/*",
    "dependenciesAllowed": false,
    "name": "domain-models-no-imports"
  },
  {
    "filePattern": "*/domain/*_repository.dart",
    "exclusiveDependencies": ["*/data/*"],
    "name": "repositories-only-data"
  },
  {
    "filePattern": "*/presentation/*",
    "forbiddenDependencies": ["*/data/*"],
    "name": "presentation-no-data"
  }
]
```

#### MVVM (`*viewmodel.dart`, `*screen.dart`)

```json
[
  {
    "filePattern": "*viewmodel.dart",
    "forbiddenDependencies": ["*_screen.dart"],
    "name": "viewmodels-no-screens"
  },
  {
    "filePattern": "*screen.dart",
    "exclusiveDependencies": ["*_viewmodel.dart", "*_widget.dart"],
    "name": "screens-only-widgets-and-viewmodels"
  }
]
```

#### Feature-based (directories named by feature)

```json
[
  {
    "filePattern": "*/features/*/data/*",
    "exclusiveDependencies": ["*/features/*/domain/*"],
    "name": "feature-data-depends-on-domain"
  },
  {
    "filePattern": "*/features/*/domain/*",
    "dependenciesAllowed": false,
    "name": "feature-domain-no-imports"
  }
]
```

#### Generic / starter config

If the architecture is unclear or doesn't match a specific pattern, use this conservative starter:

```json
[
  {
    "filePattern": "*/model/*",
    "dependenciesAllowed": false,
    "name": "models-no-imports"
  },
  {
    "filePattern": "*/data/*_repository.dart",
    "exclusiveDependencies": ["*_datasource.dart"],
    "name": "repositories-only-datasources"
  }
]
```

### Customization guidelines

- Start with a small set of rules (2-4). You can add more as your architecture stabilizes.
- `filePattern` matches against the full file path relative to `lib/`. Use `*` as a wildcard.
- Paths are normalized to forward slashes before matching, so a pattern written with `/` also matches files on Windows. **Patterns must use `/` too**: EagleEye rejects a `filePattern` containing a backslash, because such a pattern would silently match no files.
- Each file must match **at most one** rule. EagleEye validates the configuration before analyzing directives and exits with code 1 when a file matches more than one rule.
- Only **internal dependencies** are checked: `package:<app>/...` URIs and relative URIs that resolve into `lib/`. Imports and exports from other packages and `dart:` URIs are ignored.
- **Exports count as dependencies.** `export 'package:<app>/data/repo.dart';` is checked exactly like the equivalent import, because anyone importing the barrel receives that dependency. Violations are rendered with the `export` keyword.
- **Every URI of a conditional directive is checked.** In `import 'stub.dart' if (dart.library.io) 'package:<app>/data/repo.dart';`, both `stub.dart` and the configured URI are evaluated, even though only one of them is loaded at run time. The same applies to `export` directives.
- **`part` and `part of` are out of scope.** They are not dependency directives and are not checked by any rule.
- Dependency patterns are matched against the canonical `lib/...` path and its `package:<app>/...` form, so `data/*`, `lib/data/*` and `package:shop/data/*` all match the same dependency, whether it is written as a relative or a package URI.
- An empty dependency list (`forbiddenDependencies: []` or `exclusiveDependencies: []`) constrains nothing: it behaves exactly like omitting the key. Remove the key, or use `dependenciesAllowed: false` to forbid every import and export. Run with `--verbose` to see each ignored empty list.
- Each rule object must have **at most one** non-empty directive constraint of: `dependenciesAllowed: false`, `forbiddenDependencies`, or `exclusiveDependencies`. EagleEye also rejects empty or invalid `filePattern` values (unless `instantiationAllowedFiles` is set) and invalid dependency or instantiation patterns.
- `instantiationAllowedFiles` rules can coexist with directive rules on the same files. Because EagleEye uses syntactic AST parsing, non-`const` PascalCase constructor/named-constructor calls (`Foo()`, `Foo.bar()`, `new Foo()`) are flagged outside allowed files; use `allowedInstantiations` to permit value types, built-ins, or static PascalCase factories like `DateTime.now`.

---

## 3. (Optional) Configure `analysis_options.yaml`

EagleEye resolves relative imports before applying rules, so package-style imports are a style choice, not a requirement. Setting this lint rule to `error` is still recommended.

**If the file does not exist**, create it:

```yaml
analyzer:
    errors:
        avoid_relative_lib_imports: error
```

**If the file already exists**, add or merge the `errors` section:

```yaml
analyzer:
    errors:
        avoid_relative_lib_imports: error
        # ... other existing error rules
```

This prefers imports like:

```dart
// RECOMMENDED - package import
import 'package:my_app/utils/helper.dart';

// ALSO CHECKED - relative import
import '../utils/helper.dart';
```

---

## 4. Add Eagle Eye dependency

Add to `pubspec.yaml` under `dev_dependencies`:

```yaml
dev_dependencies:
    # ... existing dev dependencies
    eagle_eye: ^2.1.0
```

Then run:

```bash
dart pub get
```

Or for Flutter projects:

```bash
flutter pub get
```

---

## 5. Validate the setup

Run the CLI:

```bash
dart run eagle_eye:main
```

- **Exit code 0** with a success message: setup is correct.
- **Exit code 1** with violations listed: the rules are working — review the violations to confirm they are real issues or adjust your config.

To see every configuration, file, directive, and pattern check performed, run:

```bash
dart run eagle_eye:main --verbose
```

Verbose lines are prefixed with `[verbose]`. Use `--help` (or `-h`) to list the
available options.

To analyze only specific files, pass their paths:

```bash
dart run eagle_eye:main lib/data/user_repository.dart lib/model/user.dart
```

Paths must exist, end with `.dart`, and live under `lib/`. When no paths are
provided, EagleEye scans every Dart file in `lib/`.

To load the configuration from a different path, pass `--config` (or `-c`):

```bash
dart run eagle_eye:main --config path/to/eagle_eye_config.json
```

The default remains `eagle_eye_config.json` in the current directory. Relative
paths are resolved from the current directory; absolute paths are accepted.

### When a file cannot be analyzed

EagleEye keeps going when a single source file cannot be analyzed, so an
in-progress edit or a permission problem does not hide the rest of the result:

- **Syntax errors** — the file is parsed best-effort. Imports that appear before
  the first error are still checked, and a warning names the file and the line
  of the first error. Imports after the first error cannot be recovered. Run
  with `--verbose` to list every parser diagnostic. A syntax error does not
  change the exit code by itself.
- **Unreadable source files** — the file is named in a warning and skipped; the
  rest of `lib/` is still analyzed.
- **Invalid `pubspec.yaml` or unreadable configuration file** — the run stops
  with a friendly error and exit code 1, because the analysis cannot be set up.

Unexpected failures print a single error message instead of a stack trace; pass
`--verbose` to include the stack trace when reporting a bug.

---

## 6. Optional — integrate into CI/CD

Add to your CI pipeline (e.g. GitHub Actions, GitLab CI):

```yaml
- name: Check architecture rules
  run: dart run eagle_eye:main
```

Eagle Eye exits with code 1 on violations, so the CI step will fail automatically if architecture rules are broken. It also exits with code 1 when it cannot set up the analysis — for example when `pubspec.yaml` declares no usable app `name` or is not valid YAML — printing an actionable message instead of a stack trace.

---

## Summary

| File | Action | Purpose |
|---|---|---|
| `eagle_eye_config.json` | Create | Architecture rules |
| `analysis_options.yaml` | Optional | Enable `avoid_relative_lib_imports: error` |
| `pubspec.yaml` | Modify | Add `eagle_eye` as dev dependency |

After completing all steps, run `dart run eagle_eye:main` to confirm everything works.

---

## AI-assisted setup

You can use [this prompt](https://github.com/CodandoTV/eagle-eye/blob/main/SETUP_PROMPT.md) with an AI assistant to automatically detect your project's architecture and generate an appropriate `eagle_eye_config.json`.

---

Any problems you are facing, any suggestions you want to add, please feel free to [reach us out](mailto:gabrielbronzattimoro.es@gmail.com).
