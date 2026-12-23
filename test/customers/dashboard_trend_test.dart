import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/dashboard/cubit/dashboard_trend.dart';
import 'package:proffer/features/dashboard/widgets/dashboard_hero.dart';

import '../support/test_support.dart';

var _next = 0;
Payment _paid(int cents, int month, int day, {int year = 2026}) => Payment(
  id: 'x${_next++}',
  projectId: 'p01',
  amountCents: cents,
  date: DateTime(year, month, day),
  method: PaymentMethod.cash,
);

void main() {
  setUpAll(loadFonts);
  final today = DateTime(2026, 6, 24);

  test('positive, negative and zero', () {
    final may = _paid(100000, 5, 10);
    expect(collectedTrend([may, _paid(112400, 6, 3)], today), 124);
    expect(collectedTrend([may, _paid(50000, 6, 3)], today), -500);
    expect(collectedTrend([may, _paid(100000, 6, 3)], today), 0);
    expect(collectedTrend([may], today), -1000);
  });

  test('nothing to compare with', () {
    expect(collectedTrend([], today), 0);
    expect(collectedTrend([_paid(5000, 6, 3)], today), isNull);
  });

  test('only the same days of last month count', () {
    final payments = [
      _paid(100, 5, 24),
      _paid(900, 5, 25), // later in the month than today
      _paid(900, 4, 10),
      _paid(200, 6, 24),
      _paid(900, 6, 25), // in the future
    ];
    expect(collectedTrend(payments, today), 1000);
  });

  test('months of different length and the new year', () {
    // 30 June is the last day, so 31 May counts too.
    expect(
      collectedTrend([
        _paid(100, 5, 31),
        _paid(100, 6, 30),
      ], DateTime(2026, 6, 30)),
      0,
    );
    // 30 March has no 30 February: all of February counts, no March day.
    expect(
      collectedTrend([
        _paid(100, 2, 28),
        _paid(150, 3, 1),
      ], DateTime(2026, 3, 30)),
      500,
    );
    expect(
      collectedTrend([
        _paid(100, 12, 5, year: 2025),
        _paid(200, 1, 5),
      ], DateTime(2026, 1, 10)),
      1000,
    );
  });

  test('is written with its sign, in the app language', () {
    addTearDown(() => Intl.defaultLocale = null);
    Intl.defaultLocale = 'en';
    expect(formatTrend(124), '+12.4%');
    expect(formatTrend(-500), '-50%');
    expect(formatTrend(0), '0%');
    expect(formatTrend(50000), '+999%');
  });

  testWidgets('changes on the dashboard after a payment', (tester) async {
    usePhone(tester, small: true);
    final services = await signedInTestServices();
    await tester.pumpWidget(ProfferApp(services: services));
    await tester.pumpAndSettle();
    final payments = await services.repositories.payments.getAll();
    final before = formatTrend(collectedTrend(payments, AppClock.today)!);
    expect(find.text(before), findsOneWidget);
    expect(find.text('12.4%'), findsNothing);

    await services.repositories.payments.save(_paid(100000, 6, 23));
    await tester.pumpAndSettle();
    expect(find.text(before), findsNothing);
    await tester.tap(find.byType(Tooltip).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('same days last month'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
