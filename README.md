[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](https://github.com/CodandoTV/eagle-eye/issues)[![Pub Version](https://img.shields.io/pub/v/eagle_eye?style=flat)](https://pub.dev/packages/eagle_eye)

# EagleEye

**EagleEye** is a Dart CLI tool for **detecting architecture violations** in Dart projects.  

📚 Check our documentation [here](https://codandotv.github.io/eagle-eye/).

## Minimum Requirements

### Dart Package

- Dart 3.8+

---

## Features

- Analyze Dart project files for architectural rules.
- Validate the configuration before analysis, rejecting malformed rules and
  files matched by more than one rule.
- Detect forbidden dependencies based on configurable patterns.
- Check `import` and `export` directives, including every conditional URI.
- Lightweight CLI, easy to integrate into your project workflow.

---

## How to install?

```yaml
dev_dependencies:
    ...
    eagle_eye: ^version
```

## Getting Started

### Quick setup

1. **(Optional) Prefer package-style imports** in `analysis_options.yaml`:

```yaml
analyzer:
    errors:
        avoid_relative_lib_imports: error
```

EagleEye resolves relative imports too, so this lint is a style choice rather
than a requirement.

2. **Create `eagle_eye_config.json`** at your project root:

```json
[
  {
    "filePattern": "*/model/*",
    "dependenciesAllowed": false,
    "name": "models-no-imports"
  },
  {
    "filePattern": "*viewmodel.dart",
    "forbiddenDependencies": ["*_screen.dart"],
    "name": "viewmodels-no-screens"
  },
  {
    "instantiationAllowedFiles": ["*dependency_injection.dart"],
    "allowedInstantiations": ["Duration", "*Exception"],
    "name": "di-only-in-composition-root"
  }
]
```

3. **Add the dependency** to `pubspec.yaml`:

```yaml
dev_dependencies:
    eagle_eye: ^2.1.0
```

4. **Run it:**

```sh
dart run eagle_eye:main
```

### Verbose mode

Pass `--verbose` (or `-v`) to print every configuration, file, directive, and
pattern check performed by Eagle Eye:

```sh
dart run eagle_eye:main --verbose
```

Verbose lines are prefixed with `[verbose]` on stdout, so regular output stays
unchanged when the flag is omitted. Use `--help` to see all available options.

### Checking specific files

Pass one or more file paths to analyze only those files:

```sh
dart run eagle_eye:main lib/data/user_repository.dart lib/model/user.dart
```

Paths must exist, end with `.dart`, and live under `lib/`. When no paths are
given, EagleEye keeps scanning all Dart files in `lib/`. Configuration conflict
validation also applies only to the files being checked.

### Using a custom configuration file

By default, EagleEye reads `eagle_eye_config.json` from the current directory.
Pass `--config` (or `-c`) to load the rules from another path:

```sh
dart run eagle_eye:main --config path/to/eagle_eye_config.json
```

The path is resolved from the current directory, and absolute paths are also
accepted. When the flag is omitted, the default `eagle_eye_config.json` lookup
is unchanged.

### Auto-generate config with a prompt

You can use [this prompt](./SETUP_PROMPT.md) with an AI assistant to automatically detect your architecture and generate an `eagle_eye_config.json` with the right rules.

For the full setup guide with architecture-specific templates and customization guidelines, see the [Getting Started documentation](https://codandotv.github.io/eagle-eye/1-getting-started/).
