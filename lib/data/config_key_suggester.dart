import 'dart:math';

/// Suggests the closest valid configuration key for a mistyped key.
class ConfigKeySuggester {
  /// Returns the candidate closest to [unknownKey] when it is within the
  /// accepted edit distance, or `null` when no candidate is close enough.
  ///
  /// The comparison is case-insensitive and the accepted distance grows with
  /// the length of [unknownKey], so a one-character typo in a long key is
  /// still suggested while an unrelated short word is not.
  static String? suggest({
    required String unknownKey,
    required List<String> candidates,
  }) {
    if (candidates.isEmpty) {
      return null;
    }
    final threshold = max(2, unknownKey.length ~/ 3);
    final normalizedUnknown = unknownKey.toLowerCase();
    String? closest;
    var closestDistance = threshold + 1;
    for (final candidate in candidates) {
      final distance = _distance(normalizedUnknown, candidate.toLowerCase());
      if (distance < closestDistance) {
        closest = candidate;
        closestDistance = distance;
      }
    }
    return closestDistance <= threshold ? closest : null;
  }

  static int _distance(String source, String target) {
    if (source.isEmpty) {
      return target.length;
    }
    if (target.isEmpty) {
      return source.length;
    }
    var previous = List<int>.generate(target.length + 1, (index) => index);
    for (var row = 1; row <= source.length; row++) {
      final current = List<int>.filled(target.length + 1, 0);
      current[0] = row;
      for (var column = 1; column <= target.length; column++) {
        final substitution = source[row - 1] == target[column - 1] ? 0 : 1;
        current[column] = min(
          current[column - 1] + 1,
          min(previous[column] + 1, previous[column - 1] + substitution),
        );
      }
      previous = current;
    }
    return previous[target.length];
  }
}
