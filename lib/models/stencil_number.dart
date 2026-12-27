/// Rules for the number shown on the stencil (e.g. a taxi number "8").
class StencilNumber {
  StencilNumber._();

  static const String defaultValue = '8';

  /// Longest number accepted (enough for route numbers such as "1050").
  static const int maxLength = 4;
  static const int maxValue = 9999;

  static final RegExp _digits = RegExp(r'^\d+$');

  /// A valid stencil number: 1..[maxLength] digits.
  static bool isValid(String? s) =>
      s != null && s.isNotEmpty && s.length <= maxLength && _digits.hasMatch(s);

  /// Whether a partially typed value is acceptable (empty allowed).
  static bool isAcceptableInput(String s) =>
      s.isEmpty || (s.length <= maxLength && _digits.hasMatch(s));

  /// Keeps only digits, trimmed to [maxLength]; falls back to [defaultValue].
  static String sanitize(String? s) {
    final digits = (s ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return defaultValue;
    return digits.length > maxLength ? digits.substring(0, maxLength) : digits;
  }

  /// Adds [delta], clamped to 0..[maxValue]. Leading zeros are dropped.
  static String step(String s, int delta) {
    final n = int.tryParse(s) ?? int.parse(defaultValue);
    return (n + delta).clamp(0, maxValue).toString();
  }
}
