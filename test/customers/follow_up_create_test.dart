import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/features/follow_ups/cubit/follow_ups_cubit.dart';
import 'package:proffer/features/follow_ups/widgets/follow_up_sheet.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

final _today = DateTime(2026, 6, 24);

Finder get _bellWithDot => find.byWidgetPredicate(
  (w) => w is IconSquareButton && w.icon == AppIcons.bell && w.badge,
);

void main() {
  setUpAll(loadFonts);

  test('the date must be today or later', () {
    expect(checkFollowUpDate(null, _today), FollowUpDateError.missing);
    expect(
      checkFollowUpDate(DateTime(2026, 6, 23), _today),
      FollowUpDateError.past,
    );
    expect(checkFollowUpDate(_today, _today), isNull);
    expect(checkFollowUpDate(DateTime(2026, 7, 1), _today), isNull);
  });

  test('a new follow-up is open and keeps the date only', () {
    final f = newFollowUp(
      'l03',
      DateTime(2026, 6, 25, 15, 30),
      'Call',
      makeId: () => 'x',
    );
    expect(f.id, 'x');
    expect(f.dueDate, DateTime(2026, 6, 25));
    expect(f.isDone, isFalse);
  });

  test('rescheduling moves the due date', () async {
    final repos = AppServices.fake().repositories;
    final cubit = FollowUpsCubit(
      followUps: repos.followUps,
      contacts: repos.contacts,
    );
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.overdue, hasLength(1));
    await cubit.reschedule(cubit.state.overdue.single.followUp, _today);
    await cubit.load();
    expect(cubit.state.overdue, isEmpty);
    expect((await repos.followUps.getById('f02'))!.dueDate, _today);
  });

  testWidgets('a follow-up for today shows in Today\'s focus', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
    await tester.pumpAndSettle();
    expect(find.text('Sofia Anders'), findsNothing);

    await tester.tap(find.text('Customers').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sofia Anders'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Follow-up'));
    await tester.tap(find.text('Follow-up'));
    await tester.pumpAndSettle();
    expect(find.text('New follow-up'), findsOneWidget);
    expect(find.text('Jun 24, 2026'), findsOneWidget); // today by default
    await tester.enterText(find.byType(TextFormField).last, 'Intro call');
    await tester.tap(find.text('Save follow-up'));
    await tester.pumpAndSettle();
    expect(find.text('Follow-up set for Jun 24, 2026'), findsOneWidget);

    await tester.tap(find.text('Overview').last);
    await tester.pumpAndSettle();
    expect(find.text('Sofia Anders'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a past date is refused', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
    await tester.pumpAndSettle();
    await tester.tap(_bellWithDot);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reschedule').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jun 24, 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Pick today or a later date'), findsOneWidget);
    await tester.tap(find.text('Reschedule').last);
    await tester.pumpAndSettle();
    expect(find.text('Reschedule follow-up'), findsOneWidget);
  });

  testWidgets('rescheduling the overdue one removes the red dot', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
    await tester.pumpAndSettle();
    expect(_bellWithDot, findsOneWidget);

    await tester.tap(_bellWithDot);
    await tester.pumpAndSettle();
    expect(find.text('Overdue · 1'), findsOneWidget);
    // The first card is the overdue one; its date starts at today.
    await tester.tap(find.byTooltip('Reschedule').first);
    await tester.pumpAndSettle();
    expect(find.text('Reschedule follow-up'), findsOneWidget);
    await tester.tap(find.text('Reschedule').last);
    await tester.pumpAndSettle();
    expect(find.text('Overdue · 1'), findsNothing);
    expect(find.text('Today · 2'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_bellWithDot, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
