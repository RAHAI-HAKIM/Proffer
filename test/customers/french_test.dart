// B's screens in French on a small 360 dp phone: translated, no overflow.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/app/settings_store.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/customers/screens/contact_detail_screen.dart';
import 'package:proffer/features/follow_ups/screens/follow_ups_screen.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

Future<void> _pumpFrench(WidgetTester tester) async {
  usePhone(tester, small: true);
  final services = AppServices.fake();
  await services.settings.setLanguage(AppLanguage.french);
  addTearDown(() => Intl.defaultLocale = 'en_US');
  await tester.pumpWidget(ProfferApp(services: services, signedInAs: 'demo'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Scrolls the page's list until [text] is built and on screen.
Future<void> _see(WidgetTester tester, String text) async {
  for (var i = 0; i < 30 && find.text(text).evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -150));
    await tester.pumpAndSettle();
  }
  expect(find.text(text), findsWidgets);
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> _scrollToTop(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    await tester.pumpAndSettle();
  }
}

/// Scrolls the visible list to the end, so every row gets laid out.
Future<void> _scrollThrough(WidgetTester tester) async {
  final list = find.byType(ListView).first;
  for (var i = 0; i < 12; i++) {
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('the dashboard is in French', (tester) async {
    await _pumpFrench(tester);
    expect(find.text('Bonjour, Alex'), findsOneWidget);
    expect(find.text('Attendu ce mois-ci'), findsOneWidget);
    expect(find.text('En un coup d\'œil'), findsOneWidget);
    await _see(tester, '1 en retard');
    await _scrollThrough(tester);
    expect(find.text('Actions rapides'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('customers, a lead and the sheets are in French', (tester) async {
    await _pumpFrench(tester);
    await _tap(tester, find.text('Clients').last);
    expect(find.text('Pipeline des prospects'), findsOneWidget);
    await _see(tester, 'Ajouté il y a 2 h');
    await _scrollThrough(tester);
    expect(tester.takeException(), isNull);

    await _scrollToTop(tester);
    await _tap(
      tester,
      find.descendant(
        of: find.byType(SegmentedToggle<ContactType>),
        matching: find.text('Clients'),
      ),
    );
    expect(find.text('Tous les clients'), findsOneWidget);
    await _scrollThrough(tester);
    expect(tester.takeException(), isNull);

    await _scrollToTop(tester);
    await _tap(tester, find.text('Prospects'));
    await _tap(tester, find.text('Maya Chen'));
    expect(find.byType(ContactDetailScreen), findsOneWidget);
    expect(find.text('Ajouté le 12 juin 2026'), findsOneWidget);
    expect(find.text('1 relance ouverte'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    await _see(tester, 'Convertir en client');
    expect(tester.takeException(), isNull);

    await _tap(tester, find.text('Modifier'));
    expect(find.text('Modifier le prospect'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('follow-ups are in French', (tester) async {
    await _pumpFrench(tester);
    await _see(tester, 'Tout voir');
    await _tap(tester, find.text('Tout voir'));
    expect(find.byType(FollowUpsScreen), findsOneWidget);
    expect(find.text('En retard · 1'), findsOneWidget);
    expect(find.text('Prévue le 23 juin 2026'), findsOneWidget);
    expect(find.text('Fait'), findsWidgets);

    await _tap(tester, find.byTooltip('Reporter').first);
    expect(find.text('Reporter la relance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
