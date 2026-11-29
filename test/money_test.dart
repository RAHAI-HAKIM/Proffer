import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/core/dates.dart';
import 'package:proffer/core/money.dart';

void main() {
  test('formatMoney groups thousands and shows cents only when needed', () {
    expect(formatMoney(0), r'$0');
    expect(formatMoney(5), r'$0.05');
    expect(formatMoney(893000), r'$8,930');
    expect(formatMoney(893000, decimals: true), r'$8,930.00');
    expect(formatMoney(125050), r'$1,250.50');
    expect(formatMoney(123456789), r'$1,234,567.89');
    expect(formatMoney(-75000), r'-$750');
  });

  test('formatCompact shortens from one thousand dollars up', () {
    expect(formatCompact(1860000), r'$18.6k');
    expect(formatCompact(100000), r'$1.0k');
    expect(formatCompact(99900), r'$999');
  });

  test('parseCents reads typed amounts', () {
    expect(parseCents(r'$1,250.50'), 125050);
    expect(parseCents('625'), 62500);
    expect(parseCents(' 625.5 '), 62550);
    expect(parseCents('0.05'), 5);
    expect(parseCents('0'), 0);
  });

  test('parseCents rejects anything else', () {
    for (final input in ['', r'$', 'abc', '-5', '1.234', '1.', '.5', '1e3']) {
      expect(parseCents(input), isNull, reason: '"$input"');
    }
    expect(parseCents('1234567890'), isNull);
  });

  test('dates are formatted as in the design', () {
    final day = DateTime(2026, 6, 24, 9);
    expect(formatDate(day), 'Jun 24, 2026');
    expect(formatDate(DateTime(2026, 7, 8)), 'Jul 08, 2026');
    expect(formatLongDate(day), 'Wednesday, 24 June');
    expect(formatMonthName(day), 'June');
    expect(formatMonthShort(day), 'JUN');
    expect(dateOnly(day), DateTime(2026, 6, 24));
  });
}
