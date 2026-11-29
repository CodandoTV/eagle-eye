/// Formats the user-facing label of a rule from its zero-based [index] and
/// its optional [name].
///
/// A `null`, empty, or whitespace-only [name] leaves the rule unnamed, and a
/// padded name is trimmed before it is shown. The JSON converter and the
/// configuration validator both use this helper, so the same rule is labeled
/// identically no matter which error surfaces first.
String formatRuleLabel(int index, String? name) {
  final trimmed = name?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return 'Rule #${index + 1}';
  }
  return 'Rule #${index + 1} ("$trimmed")';
}
