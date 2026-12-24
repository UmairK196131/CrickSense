import 'package:cricksense/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('email', () {
    test('accepts valid addresses', () {
      expect(Validators.email('ali@uni.edu.pk'), isNull);
      expect(Validators.email('  sara.ahmed@example.com '), isNull);
    });
    test('rejects invalid addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('ali@'), isNotNull);
      expect(Validators.email('ali.example.com'), isNotNull);
    });
  });

  group('password', () {
    test('requires 8+ characters with a letter and a number', () {
      expect(Validators.password('Bowler2026'), isNull);
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
    });
    test('confirm must match', () {
      final check = Validators.confirm(() => 'Bowler2026');
      expect(check('Bowler2026'), isNull);
      expect(check('Bowler2027'), isNotNull);
      expect(check(''), isNotNull);
    });
  });

  test('full name', () {
    expect(Validators.fullName('Ali Raza'), isNull);
    expect(Validators.fullName(' A '), isNotNull);
  });

  test('optional number range', () {
    final speed = Validators.optionalNumber(min: 1, max: 200, positive: true);
    expect(speed(''), isNull);
    expect(speed('132.5'), isNull);
    expect(speed('0'), isNotNull);
    expect(speed('250'), isNotNull);
    expect(speed('fast'), isNotNull);
  });
}
