import 'package:cricksense/core/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing values are never shown as numbers', () {
    expect(Fmt.speed(null), '-');
    expect(Fmt.percent(null), '-');
    expect(Fmt.consistency(null), 'Insufficient Data');
  });

  test('values are formatted', () {
    expect(Fmt.speed(129.6), '129.6 km/h');
    expect(Fmt.percent(66.666), '66.7%');
    expect(Fmt.duration(75), '01:15');
    expect(Fmt.duration(3725), '1:02:05');
    expect(Fmt.fileSize(2048), '2.0 KB');
  });
}
