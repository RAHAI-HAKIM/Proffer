import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/customers/cubit/contact_detail_cubit.dart';

import '../support/test_support.dart';

FollowUp _f(String id, int day, {int? doneDay}) => FollowUp(
  id: id,
  contactId: 'c',
  dueDate: DateTime(2026, 6, day),
  completedAt: doneDay == null ? null : DateTime(2026, 6, doneDay, 12),
);

void main() {
  setUpAll(loadFonts);

  test('history lists open ones by due date, then done ones', () {
    final sorted = sortFollowUps([
      _f('done-old', 10, doneDay: 11),
      _f('open-late', 30),
      _f('done-new', 12, doneDay: 20),
      _f('open-soon', 25),
    ]);
    expect(sorted.map((f) => f.id), [
      'open-soon',
      'open-late',
      'done-new',
      'done-old',
    ]);
  });

  testWidgets('the detail screen shows the history and the open count', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customers').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maya Chen'));
    await tester.pumpAndSettle();

    expect(find.text('1 open follow-up'), findsOneWidget);
    expect(find.text('Confirm redesign scope'), findsOneWidget);

    // A second one, then mark the first done.
    await tester.ensureVisible(find.text('Follow-up'));
    await tester.tap(find.text('Follow-up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save follow-up'));
    await tester.pumpAndSettle();
    expect(find.text('2 open follow-ups'), findsOneWidget);

    await tester.ensureVisible(find.text('Done').first);
    await tester.tap(find.text('Done').first);
    await tester.pumpAndSettle();
    expect(find.text('Done Jun 24, 2026'), findsOneWidget);
    // Back up to the count, which the lazy list may have dropped.
    await tester.dragUntilVisible(
      find.text('1 open follow-up'),
      find.byType(ListView),
      const Offset(0, 200),
    );
    expect(find.text('1 open follow-up'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
