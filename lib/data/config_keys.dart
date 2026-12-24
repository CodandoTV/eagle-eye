/// Define the configuration keys used by the developer when the configuration
/// file is created.
class ConfigKeys {
  /// JSON key for enabling or disabling all dependencies in a rule item.
  static const dependenciesAllowedEagleItemKey = 'dependenciesAllowed';

  /// JSON key for the list of forbidden dependency patterns.
  static const forbiddenDependenciesEagleItemKey = 'forbiddenDependencies';

  /// JSON key for the list of allowed dependency patterns.
  static const exclusiveDependenciesEagleItemKey = 'exclusiveDependencies';

  /// JSON key for file patterns allowed to instantiate classes.
  static const instantiationAllowedFilesEagleItemKey =
      'instantiationAllowedFiles';

  /// JSON key for type/constructor patterns always allowed to be instantiated.
  static const allowedInstantiationsEagleItemKey = 'allowedInstantiations';

  /// JSON key for the file-matching pattern.
  static const filePatternEagleItemKey = 'filePattern';

  /// JSON key for the optional human-readable rule name.
  static const nameEagleItemKey = 'name';

  /// Every key accepted inside a rule item, in validation order.
  static const validItemKeys = <String>[
    filePatternEagleItemKey,
    dependenciesAllowedEagleItemKey,
    exclusiveDependenciesEagleItemKey,
    forbiddenDependenciesEagleItemKey,
    instantiationAllowedFilesEagleItemKey,
    allowedInstantiationsEagleItemKey,
    nameEagleItemKey,
  ];

  /// Deprecated version 1 keys mapped to the snippet that replaces them.
  static const deprecatedItemKeys = <String, String>{
    'doNotWithPatterns': 'use "forbiddenDependencies"',
    'justWithPatterns': 'use "exclusiveDependencies"',
    'noDependsEnabled': 'set "dependenciesAllowed": false',
  };
}
