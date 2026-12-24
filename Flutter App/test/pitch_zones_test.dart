import 'package:cricksense/core/pitch_zones.dart';
import 'package:flutter_test/flutter_test.dart';

double yFor(double metres) => metres / PitchZones.pitchLengthM;
double xFor(double offsetOffSideMetres) => 0.5 - offsetOffSideMetres / PitchZones.pitchWidthM;

void main() {
  test('length bands from distance to the batter\'s stumps', () {
    expect(PitchZones.lengthFor(yFor(1)), 'Yorker');
    expect(PitchZones.lengthFor(yFor(4)), 'Full Length');
    expect(PitchZones.lengthFor(yFor(7)), 'Good Length');
    expect(PitchZones.lengthFor(yFor(9)), 'Short of Good Length');
    expect(PitchZones.lengthFor(yFor(11)), 'Short Ball');
    expect(PitchZones.lengthFor(yFor(13)), 'Bouncer');
  });

  test('line bands from lateral offset (off side positive)', () {
    expect(PitchZones.lineFor(0.5), 'Middle Stump');
    expect(PitchZones.lineFor(xFor(0.10)), 'Off Stump');
    expect(PitchZones.lineFor(xFor(0.30)), 'Outside Off');
    expect(PitchZones.lineFor(xFor(0.80)), 'Wide Outside Off');
    expect(PitchZones.lineFor(xFor(-0.10)), 'Leg Stump');
    expect(PitchZones.lineFor(xFor(-0.40)), 'Outside Leg');
  });

  test('label combines length, line and distance', () {
    expect(PitchZones.label(0.5, yFor(7)), 'Good Length / Middle Stump (7.0 m)');
  });
}
