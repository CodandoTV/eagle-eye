# Existing rules 📐

We have several rules already defined in the plugin. You can create some rule too, take a look in our section about [contributions](./3-contributions.md).

## What counts as a dependency

EagleEye treats `import` and `export` directives alike: exporting a library re-exports its contents, so a forbidden or non-exclusive export is reported exactly like the equivalent import. Every URI of a conditional directive is checked — in `import 'web.dart' if (dart.library.io) 'io.dart';` both URIs are evaluated even though only one is loaded at run time. Violations show the directive keyword (`import` or `export`), and `dependenciesAllowed: false` reports an export as `no-dependencies-allowed`.

`part` and `part of` directives are out of scope and are not checked by dependency rules.

## Forbidden Dependencies Rule

!!! warning "Deprecated - Only available before v2.0.0"

    The `DoNotWithRule` specifies that a set of file should not depend on certain files. For example:

    ```json
    // your-project-root/eagle_eye_config.json
    {
      "filePattern": "*viewmodel.dart",
      "doNotWithPatterns": ["*_screen.dart"]
    },
    ```

The `Forbidden Dependencies Rule` specifies that a set of file should not depend on certain files. For example:

```json
// your-project-root/eagle_eye_config.json
{
  "filePattern": "*viewmodel.dart",
  "forbiddenDependencies": ["*_screen.dart"]
},
```

In this case, all files that has the suffix `viewmodel.dart` should not depend on any file whose name includes '_screen.dart'.

## Exclusive Dependencies Rule

!!! warning "Deprecated - Only available before v2.0.0"

    The `JustWithRule` specifies that some files should depend on certain files. For example:

    ```json
    // your-project-root/eagle_eye_config.json
    {
      "filePattern": "*repository.dart",
      "justWithPatterns": ["*_datasources.dart"]
    },
    ```

The `Exclusive Dependencies Rule` specifies that some files should depend only on certain files. A dependency is allowed when it matches **any** of the listed patterns, and a file that declares no dependency is also allowed. For example:

```json
// your-project-root/eagle_eye_config.json
{
  "filePattern": "*repository.dart",
  "exclusiveDependencies": ["*_datasources.dart"]
},
```

In this case, the our repositories should depend only on data sources.

You can also list several allowed patterns:

```json
// your-project-root/eagle_eye_config.json
{
  "filePattern": "*screen.dart",
  "exclusiveDependencies": ["*_viewmodel.dart", "*_widget.dart"]
},
```

In this case, screens may depend on view models, on widgets, on both, or on nothing — but never on anything else.

## Dependencies Allowed Rule

!!! warning "Deprecated - Only available before v2.0.0"

    The `NoDependencyRule` ensures that some files should remain free of any dependencies. For example:

    ```json
      {
        "filePattern": "*util.dart",
        "noDependsEnabled": true
      },
    ```

The `Dependencies Allowed Rule` ensures that some files should remain free of any dependencies. For example:

```json
  {
    "filePattern": "*util.dart",
    "dependenciesAllowed": false
  },
```

In this case, the all utils should be free of any internal dependencies.

## Empty dependency lists

An empty `forbiddenDependencies` or `exclusiveDependencies` list constrains nothing: EagleEye treats `[]` exactly like an omitted key, and an empty list never hides another constraint in the same rule. Run EagleEye with `--verbose` to see each ignored empty list. To forbid **every** import or export in a file, use `dependenciesAllowed: false` instead of an empty exclusive list.
