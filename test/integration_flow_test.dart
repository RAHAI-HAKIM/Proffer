// Full flows across the tabs, on a small phone with the real fonts: the
// features share the repositories, so a change in one shows in the others.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/features/dashboard/screens/dashboard_screen.dart';
import 'package:proffer/features/dashboard/widgets/glance_tile.dart';
import 'package:proffer/features/follow_ups/screens/follow_ups_screen.dart';
import 'package:proffer/features/quotes/screens/quote_preview_screen.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import 'support/test_support.dart';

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

/// A common phone; [small] is the smallest screen the app has to fit.
Future<void> _pumpApp(WidgetTester tester, {bool small = false}) async {
  tester.view.physicalSize = small
      ? const Size(360, 640)
      : const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Scrolls the visible page back to its top.
Future<void> _scrollToTop(WidgetTester tester) async {
  await tester.fling(
    find.byType(ListView).hitTestable().first,
    const Offset(0, 3000),
    4000,
  );
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester, String label) =>
    _tap(tester, find.text(label).last);

Future<void> _enter(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Finder _button(String icon) =>
    find.byWidgetPredicate((w) => w is IconSquareButton && w.icon == icon);

/// The text fields inside the open sheet, in order.
Finder get _sheetFields => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byType(TextFormField),
);

/// The figure of an Overview tile, by its label.
int _tile(WidgetTester tester, String label) =>
    tester.widget<GlanceTile>(find.widgetWithText(GlanceTile, label)).count;

void main() {
  setUpAll(_loadFonts);

  testWidgets('a new lead is searchable and counted on the Overview', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(_tile(tester, 'Active leads'), 12);

    await _tab(tester, 'Customers');
    await _tap(tester, find.text('Add'));
    expect(find.text('Add a lead'), findsOneWidget);
    await _enter(tester, _sheetFields.at(0), 'Zed Testperson');
    await _enter(tester, _sheetFields.at(1), 'Zed Studio');
    await _tap(tester, find.text('Add lead'));

    expect(tester.takeException(), isNull);
    expect(find.text('Add a lead'), findsNothing);
    expect(find.text('Zed Testperson added to leads'), findsOneWidget);

    // The search box is the only visible text field on the page.
    await _enter(tester, find.byType(TextField).hitTestable(), 'Zed');
    expect(find.text('Zed Testperson'), findsOneWidget);
    expect(find.text('Maya Chen'), findsNothing);

    await _tab(tester, 'Overview');
    expect(_tile(tester, 'Active leads'), 13);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marking a follow-up done updates the Overview', (tester) async {
    await _pumpApp(tester);
    expect(_tile(tester, 'Follow-ups'), 3);

    await _tap(tester, _button(AppIcons.bell));
    expect(find.byType(FollowUpsScreen), findsOneWidget);
    final doneButtons = find.text('Done');
    expect(doneButtons, findsNWidgets(3));
    await _tap(tester, doneButtons.first);
    expect(doneButtons, findsNWidgets(2));
    await _tap(tester, _button(AppIcons.back));

    expect(_tile(tester, 'Follow-ups'), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a quote built, previewed and sent shows on the Overview', (
    tester,
  ) async {
    await _pumpApp(tester);
    expect(_tile(tester, 'Open quotes'), 5);

    await _tab(tester, 'Quotes');
    await _tap(tester, find.text('New quote'));
    expect(find.text(r'$2,500.00'), findsOneWidget);

    // Add a $500 line item.
    await _tap(tester, find.text('+ Add item'));
    expect(find.text('Add a line item'), findsOneWidget);
    await _enter(tester, _sheetFields.at(0), 'Extra page');
    await _enter(tester, _sheetFields.at(2), '500');
    await _tap(tester, find.text('+ Add to quotation'));
    expect(find.text('Add a line item'), findsNothing);
    expect(find.text(r'$3,000.00'), findsOneWidget);

    await _tap(tester, find.text('Preview quote'));
    expect(find.byType(QuotePreviewScreen), findsOneWidget);
    expect(find.text(r'$3,000.00'), findsWidgets);

    await _tap(tester, find.text('Mark as sent'));
    expect(find.text('Quote marked as sent'), findsOneWidget);
    expect(find.text('Accept quote'), findsOneWidget);
    expect(find.text('Reject quote'), findsOneWidget);

    await _tap(tester, _button(AppIcons.back));
    await _tab(tester, 'Overview');
    expect(_tile(tester, 'Open quotes'), 6);
    expect(tester.takeException(), isNull);
  });

  testWidgets('labels are never cut off, on the smallest or a common phone', (
    tester,
  ) async {
    for (final small in [true, false]) {
      await _pumpApp(tester, small: small);
      for (final label in ['Active leads', 'Open quotes', 'Paid invoices']) {
        await tester.dragUntilVisible(
          find.text(label),
          find.byType(ListView).hitTestable().first,
          const Offset(0, -150),
        );
        // A FittedBox shrinks the text, so its drawn right edge must stay
        // inside the tile's padding.
        final textRight = tester.getBottomRight(find.text(label)).dx;
        final tileRight = tester
            .getTopRight(find.widgetWithText(GlanceTile, label))
            .dx;
        expect(textRight, lessThanOrEqualTo(tileRight - 16 + 0.5));
      }
      await _scrollToTop(tester);
      await _tab(tester, 'Customers');
      for (final text in ['Contacted', 'Follow-up', 'Maya Chen']) {
        expect(find.text(text), findsWidgets, reason: '$text $small');
      }
      await _tab(tester, 'Overview');
    }

    // On a common phone the hero keeps the design: text and button side by
    // side.
    await _pumpApp(tester);
    final hot = tester.getCenter(find.text('2 hot leads')).dy;
    final review = tester.getCenter(find.text('Review newest')).dy;
    expect((hot - review).abs(), lessThan(30));
  });

  testWidgets('the Overview quick actions open the add and payment sheets', (
    tester,
  ) async {
    await _pumpApp(tester);
    // The quick actions are at the bottom of the page.
    await tester.dragUntilVisible(
      find.text('Record payment'),
      find.byType(ListView).hitTestable().first,
      const Offset(0, -200),
    );

    await _tap(tester, find.text('Add lead'));
    expect(find.text('Add a lead'), findsOneWidget);
    await _tap(tester, _button(AppIcons.close));
    expect(find.byType(BottomSheet), findsNothing);

    await _tap(tester, find.text('Record payment'));
    expect(find.text('Record a payment'), findsOneWidget);
    await _enter(tester, _sheetFields.first, '100');
    await _tap(tester, find.textContaining('Record \$100'));

    expect(tester.takeException(), isNull);
    expect(find.byType(BottomSheet), findsNothing);
    // Still on the Overview, and its figures moved.
    expect(find.byType(DashboardScreen), findsOneWidget);
    await _scrollToTop(tester);
    expect(find.text(r'$3,550'), findsWidgets);
  });

  for (final brightness in Brightness.values) {
    testWidgets('every screen and sheet fits the smallest phone, '
        '${brightness.name}, with the keyboard up', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpApp(tester, small: true);

      Future<void> keyboard(bool up) async {
        tester.view.viewInsets = up
            ? const FakeViewPadding(bottom: 280)
            : FakeViewPadding.zero;
        await tester.pumpAndSettle();
      }

      addTearDown(tester.view.resetViewInsets);

      // Each tab, scrolled to the bottom, must not overflow.
      for (final label in ['Overview', 'Customers', 'Quotes', 'Payments']) {
        await _tab(tester, label);
        await tester.fling(
          find.byType(ListView).hitTestable().first,
          const Offset(0, -3000),
          4000,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$label screen');
      }

      // Each sheet, with the keyboard raised over a focused field.
      Future<void> sheet(String tab, Finder opener, String title) async {
        await _tab(tester, tab);
        await _scrollToTop(tester);
        if (tab == 'Quotes') {
          await _tap(tester, find.text('New quote'));
        }
        await _tap(tester, opener);
        final heading = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(title),
        );
        expect(heading, findsOneWidget);
        await keyboard(true);
        await _tap(tester, _sheetFields.first);
        expect(tester.takeException(), isNull, reason: title);
        // The sheet's title and the focused field stay above the keyboard.
        expect(
          tester.getBottomLeft(heading).dy,
          lessThan(640 - 280),
          reason: title,
        );
        expect(
          tester.getBottomLeft(_sheetFields.first).dy,
          lessThanOrEqualTo(640 - 280),
          reason: '$title field',
        );
        await keyboard(false);
        await _tap(tester, _button(AppIcons.close));
        expect(find.byType(BottomSheet), findsNothing);
      }

      await sheet('Customers', find.text('Add'), 'Add a lead');
      await sheet('Quotes', find.text('+ Add item'), 'Add a line item');
      await sheet(
        'Payments',
        find.text('Record a payment').first,
        'Record a payment',
      );
    });
  }

  testWidgets('record a payment updates Payments and the Overview', (
    tester,
  ) async {
    await _pumpApp(tester);
    // The Overview already shows the outstanding balance.
    expect(find.text(r'$3,650'), findsWidgets);

    await _tab(tester, 'Payments');
    expect(find.text(r'$3,650'), findsWidgets);

    await _tap(tester, find.text('Record a payment').first);
    expect(find.byType(BottomSheet), findsOneWidget);
    // The first open invoice is Website redesign, $1,250 remaining.
    await _enter(tester, _sheetFields.first, '625');
    await _tap(tester, find.textContaining('Record \$625'));

    expect(tester.takeException(), isNull);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text(r'$625 remaining'), findsOneWidget);
    await _scrollToTop(tester);
    expect(find.text(r'$3,025'), findsOneWidget);

    await _tab(tester, 'Overview');
    await _scrollToTop(tester);
    expect(find.text(r'$3,025'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
