import 'dart:ui' show FontVariation;

/// Bundled number styles. All fonts ship with the app (see `assets/fonts`),
/// so rendering is identical on every device and fully offline.
enum StencilFont {
  classic(family: 'ArchivoBlack', digitBottom: -0.012, digitTop: 0.700),
  digital(family: 'DSEG7', digitBottom: 0.0, digitTop: 1.0),
  sport(family: 'RussoOne', digitBottom: -0.010, digitTop: 0.710),
  square(family: 'Bungee', digitBottom: -0.015, digitTop: 0.735),
  condensed(
    family: 'Oswald',
    digitBottom: -0.015,
    digitTop: 0.822,
    weight: 700,
  ),
  minimal(family: 'Outfit', digitBottom: -0.011, digitTop: 0.714, weight: 600),
  futuristic(
    family: 'Orbitron',
    digitBottom: 0.0,
    digitTop: 0.721,
    weight: 900,
  );

  const StencilFont({
    required this.family,
    required this.digitBottom,
    required this.digitTop,
    this.weight,
  });

  final String family;

  /// Digit ink bounds relative to the baseline, in em units (measured from
  /// the font files). Used to center digits optically instead of by line box.
  final double digitBottom;
  final double digitTop;

  /// Weight axis value for variable fonts.
  final double? weight;

  double get digitHeight => digitTop - digitBottom;

  List<FontVariation> get variations =>
      weight == null ? const [] : [FontVariation('wght', weight!)];

  /// Left/right side bearing (em) of a character, i.e. the empty space
  /// between the glyph's advance box and its ink. Used to center the visible
  /// ink rather than the advance boxes (DSEG's "1" is mostly empty space).
  (double, double) bearings(String char) =>
      _bearings[this]![char] ?? const (0.0, 0.0);

  static StencilFont fromName(String? name) {
    for (final f in values) {
      if (f.name == name) return f;
    }
    return StencilFont.classic;
  }
}

// Measured from the bundled font files (at the weights used above).
const Map<StencilFont, Map<String, (double, double)>> _bearings = {
  StencilFont.classic: {
    '0': (0.041, 0.041),
    '1': (0.105, 0.043),
    '2': (0.049, 0.048),
    '3': (0.042, 0.042),
    '4': (0.023, 0.023),
    '5': (0.039, 0.042),
    '6': (0.041, 0.036),
    '7': (0.045, 0.042),
    '8': (0.041, 0.041),
    '9': (0.036, 0.041),
    ':': (0.061, 0.060),
  },
  StencilFont.digital: {
    '0': (0.099, 0.099),
    '1': (0.593, 0.099),
    '2': (0.099, 0.099),
    '3': (0.144, 0.099),
    '4': (0.099, 0.099),
    '5': (0.099, 0.099),
    '6': (0.099, 0.099),
    '7': (0.099, 0.099),
    '8': (0.099, 0.099),
    '9': (0.099, 0.099),
    ':': (0.038, 0.038),
  },
  StencilFont.sport: {
    '0': (0.040, 0.040),
    '1': (0.000, 0.060),
    '2': (0.020, 0.030),
    '3': (0.020, 0.030),
    '4': (0.020, 0.010),
    '5': (0.020, 0.020),
    '6': (0.040, 0.020),
    '7': (0.010, 0.010),
    '8': (0.030, 0.030),
    '9': (0.020, 0.040),
    ':': (0.030, 0.030),
  },
  StencilFont.square: {
    '0': (0.058, 0.058),
    '1': (0.048, 0.039),
    '2': (0.040, 0.051),
    '3': (0.049, 0.042),
    '4': (0.063, 0.069),
    '5': (0.055, 0.043),
    '6': (0.058, 0.047),
    '7': (0.038, 0.052),
    '8': (0.047, 0.047),
    '9': (0.047, 0.058),
    ':': (0.055, 0.055),
  },
  StencilFont.condensed: {
    '0': (0.054, 0.055),
    '1': (0.022, 0.085),
    '2': (0.039, 0.028),
    '3': (0.038, 0.031),
    '4': (0.025, 0.019),
    '5': (0.043, 0.033),
    '6': (0.052, 0.041),
    '7': (0.020, 0.035),
    '8': (0.038, 0.039),
    '9': (0.039, 0.054),
    ':': (0.067, 0.059),
  },
  StencilFont.minimal: {
    '0': (0.036, 0.036),
    '1': (0.023, 0.072),
    '2': (0.026, 0.035),
    '3': (0.020, 0.036),
    '4': (0.025, 0.025),
    '5': (0.017, 0.033),
    '6': (0.029, 0.029),
    '7': (0.023, 0.024),
    '8': (0.033, 0.033),
    '9': (0.029, 0.030),
    ':': (0.058, 0.059),
  },
  StencilFont.futuristic: {
    '0': (0.057, 0.070),
    '1': (0.001, 0.001),
    '2': (0.057, 0.066),
    '3': (0.053, 0.066),
    '4': (0.006, 0.044),
    '5': (0.057, 0.066),
    '6': (0.057, 0.056),
    '7': (0.003, 0.059),
    '8': (0.057, 0.070),
    '9': (0.051, 0.067),
    ':': (0.054, 0.040),
  },
};
