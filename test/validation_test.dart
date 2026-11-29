import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/domain/calculations.dart';

void main() {
  const remaining = 125000;

  test('a missing, zero or negative amount is refused', () {
    for (final amount in [null, 0, -1]) {
      expect(validatePayment(amount, remaining), 'Enter an amount above zero');
    }
  });

  test('more than the outstanding balance is refused', () {
    expect(
      validatePayment(remaining + 1, remaining),
      'Amount exceeds the outstanding balance',
    );
  });

  test('a partial or full amount is accepted', () {
    expect(validatePayment(1, remaining), isNull);
    expect(validatePayment(62500, remaining), isNull);
    expect(validatePayment(remaining, remaining), isNull);
  });
}
