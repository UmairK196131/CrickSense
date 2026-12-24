/// Converts a tap on the pitch diagram into a line and a length.
///
/// This is a fixed geometric rule (not detection): the user taps where they
/// saw the ball pitch, and the app suggests the matching zone. The user can
/// still change the line and length afterwards.
///
/// Coordinates are normalised:
///   x: 0 = off-side edge of the pitch, 1 = leg-side edge (right-handed batter,
///      viewed from behind the bowler), 0.5 = middle stump
///   y: 0 = batter's stumps, 1 = bowler's stumps (full 20.12 m pitch)
class PitchZones {
  static const pitchLengthM = 20.12;
  static const pitchWidthM = 3.05;

  /// The diagram shows the first 14 m from the batter's stumps.
  static const visibleLengthM = 14.0;
  static double get visibleFraction => visibleLengthM / pitchLengthM;

  /// Length bands in metres from the batter's stumps (approximate guide for pace bowling).
  static const lengthBands = <(String, double, double)>[
    ('Yorker', 0, 2),
    ('Full Length', 2, 6),
    ('Good Length', 6, 8),
    ('Short of Good Length', 8, 10),
    ('Short Ball', 10, 12),
    ('Bouncer', 12, 99),
  ];

  /// Line bands as lateral distance (metres) from middle stump, positive = off side.
  static const lineBands = <(String, double, double)>[
    ('Wide Outside Off', 0.40, 99),
    ('Outside Off', 0.18, 0.40),
    ('Off Stump', 0.06, 0.18),
    ('Middle Stump', -0.06, 0.06),
    ('Leg Stump', -0.18, -0.06),
    ('Outside Leg', -99, -0.18),
  ];

  static double metresFromStumps(double y) => y * pitchLengthM;
  static double offsetFromMiddle(double x) => (0.5 - x) * pitchWidthM;

  static String lengthFor(double y) {
    final d = metresFromStumps(y);
    for (final band in lengthBands) {
      if (d >= band.$2 && d < band.$3) return band.$1;
    }
    return 'Bouncer';
  }

  static String lineFor(double x) {
    final offset = offsetFromMiddle(x);
    for (final band in lineBands) {
      if (offset >= band.$2 && offset < band.$3) return band.$1;
    }
    return 'Outside Leg';
  }

  static String label(double x, double y) => '${lengthFor(y)} / ${lineFor(x)} (${metresFromStumps(y).toStringAsFixed(1)} m)';
}
