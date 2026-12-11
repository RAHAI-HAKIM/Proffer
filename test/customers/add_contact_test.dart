import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/customers/cubit/add_contact_cubit.dart';
import 'package:proffer/l10n/app_localizations.dart';
import 'package:proffer/features/payments/screens/payments_screen.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

/// Real fonts, so text takes the same room as on a phone.
Future<void> _loadFonts() async {
  const families = {
    AppFonts.wordmark: ['CormorantGaramond-SemiBold'],
    AppFonts.heading: ['Manrope-Bold', 'Manrope-ExtraBold'],
    AppFonts.body: ['DMSans-Regular', 'DMSans-Medium', 'DMSans-Bold'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}

final en = lookupAppLocalizations(const Locale('en'));

void main() {
  setUpAll(_loadFonts);
  final now = DateTime(2026, 6, 24, 9);
  var n = 0;
  String id() => 'id${n++}';

  group('buildContactRecords', () {
    test('a lead with a date gets a follow-up', () {
      final r = buildContactRecords(
        ContactDraft(
          type: ContactType.lead,
          name: '  Test Lead ',
          company: '',
          service: 'Logo',
          priceCents: 50000,
          date: DateTime(2026, 6, 30),
          status: ProjectStatus.inProgress,
        ),
        now: now,
        makeId: id,
      );
      expect(r.contact.name, 'Test Lead');
      expect(r.contact.company, isNull);
      expect(r.contact.stage, LeadStage.newLead);
      expect(r.contact.budgetCents, 50000);
      expect(r.contact.plannedStatus, ProjectStatus.inProgress);
      expect(r.contact.createdAt, now);
      expect(r.followUp?.contactId, r.contact.id);
      expect(r.followUp?.dueDate, DateTime(2026, 6, 30));
      expect(r.project, isNull);
    });

    test('a lead without a date gets no follow-up', () {
      final r = buildContactRecords(
        const ContactDraft(type: ContactType.lead, name: 'A'),
        now: now,
        makeId: id,
      );
      expect(r.followUp, isNull);
    });

    test('a priced client with a service gets a project', () {
      final r = buildContactRecords(
        ContactDraft(
          type: ContactType.client,
          name: 'Client',
          service: 'Shop',
          priceCents: 120000,
          date: DateTime(2026, 7, 10),
        ),
        now: now,
        makeId: id,
      );
      expect(r.contact.stage, isNull);
      expect(r.contact.budgetCents, isNull);
      expect(r.project?.title, 'Shop');
      expect(r.project?.agreedPriceCents, 120000);
      expect(r.project?.deadline, DateTime(2026, 7, 10));
      expect(r.followUp, isNull);
    });

    test('a client without a price or service gets no project', () {
      for (final d in [
        const ContactDraft(type: ContactType.client, name: 'C', service: 'S'),
        const ContactDraft(
          type: ContactType.client,
          name: 'C',
          priceCents: 100,
        ),
      ]) {
        expect(buildContactRecords(d, now: now, makeId: id).project, isNull);
      }
    });
  });

  test('validators', () {
    expect(validateName('  ', en), isNotNull);
    expect(validateName('Ana', en), isNull);
    expect(validateEmail('', en), isNull);
    expect(validateEmail('nope', en), isNotNull);
    expect(validateEmail('a@b.co', en), isNull);
    expect(validatePhone('', en), isNull);
    expect(validatePhone('0666 66 66 66', en), isNull);
    expect(validatePhone('+213 (666) 66-66-66', en), isNull);
    expect(validatePhone('12345', en), isNotNull);
    expect(validatePhone('06 abc 66', en), isNotNull);
    expect(validatePrice('', en), isNull);
    expect(validatePrice('abc', en), isNotNull);
    expect(validatePrice('0', en), isNotNull);
    expect(validatePrice(r'$1,250.50', en), isNull);
  });

  group('add sheet', () {
    Future<void> pumpApp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProfferApp(services: await signedInTestServices()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Customers').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String hint, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, hint), text);

    testWidgets('a new lead appears at once and the count becomes 13', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Add lead'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsOneWidget);

      await enter(tester, 'Customer name', 'Zoe Test');
      await tester.tap(find.text('Add lead'));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('13'), findsOneWidget);
      expect(find.text('Zoe Test'), findsOneWidget);
    });

    testWidgets('a new priced client shows up in Payments', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Client'));
      await tester.pumpAndSettle();
      expect(find.text('Add a client'), findsOneWidget);

      await enter(tester, 'Client name', 'Zoe Test');
      await enter(tester, 'Optional', 'Zed Studio');
      await enter(tester, 'e.g. Website redesign', 'Zed rebrand');
      await enter(tester, r'$0.00', '1,200');
      await tester.ensureVisible(find.text('Add client'));
      await tester.tap(find.text('Add client'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);

      await tester.tap(find.text('Payments'));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentsScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zed rebrand'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(PaymentsScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Zed rebrand'), findsOneWidget);
    });
  });
}
