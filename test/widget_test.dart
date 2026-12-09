// The app shell: tabs, the two routes, sheets, Android back and both themes.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/features/customers/screens/customers_screen.dart';
import 'package:proffer/features/dashboard/screens/dashboard_screen.dart';
import 'package:proffer/features/follow_ups/screens/follow_ups_screen.dart';
import 'package:proffer/features/payments/screens/payments_screen.dart';
import 'package:proffer/features/quotes/screens/quote_preview_screen.dart';
import 'package:proffer/features/quotes/screens/quotes_screen.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import 'support/test_support.dart';

/// Loads the real fonts, so text takes the same room as on a phone.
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

/// Pumps the app on a small phone.
Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Finder _button(String icon) =>
    find.byWidgetPredicate((w) => w is IconSquareButton && w.icon == icon);

void main() {
  setUpAll(_loadFonts);

  testWidgets('the four tabs open under the same header', (tester) async {
    await _pumpApp(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);

    for (final (label, screen) in [
      ('Customers', CustomersScreen),
      ('Quotes', QuotesScreen),
      ('Payments', PaymentsScreen),
      ('Overview', DashboardScreen),
    ]) {
      await _tap(tester, find.text(label).last);
      expect(find.byType(screen), findsOneWidget);
      expect(find.byType(ProfferHeader), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('follow-ups opens inside the tab and back closes it', (
    tester,
  ) async {
    await _pumpApp(tester);

    await _tap(tester, _button(AppIcons.bell));
    expect(find.byType(FollowUpsScreen), findsOneWidget);
    expect(find.byType(ProfferHeader), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);

    await _back(tester);
    expect(find.byType(FollowUpsScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('the quote preview opens with a quote', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, find.text('Quotes'));

    await _tap(tester, find.text('New quote'));
    await _tap(tester, find.text('Preview quote'));
    expect(find.byType(QuotePreviewScreen), findsOneWidget);
    expect(find.text('Website redesign proposal'), findsWidgets);
    expect(find.text(r'$2,500.00'), findsOneWidget);

    await _tap(tester, _button(AppIcons.back));
    expect(find.byType(QuotePreviewScreen), findsNothing);
  });

  testWidgets('a tab keeps its screens, and tapping it again resets it', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tap(tester, _button(AppIcons.bell));

    await _tap(tester, find.text('Payments'));
    await _tap(tester, find.text('Overview'));
    expect(find.byType(FollowUpsScreen), findsOneWidget);

    await _tap(tester, find.text('Overview'));
    expect(find.byType(FollowUpsScreen), findsNothing);
  });

  testWidgets('back closes a sheet, then returns to Overview, then exits', (
    tester,
  ) async {
    final platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    await _pumpApp(tester);
    await _tap(tester, find.text('Customers'));

    await _tap(tester, find.text('Add'));
    expect(find.text('Add a lead'), findsOneWidget);
    // The sheet stays between the header and the bottom bar.
    expect(
      tester.getTopLeft(find.text('Add a lead')).dy,
      greaterThan(tester.getBottomLeft(find.byType(ProfferHeader)).dy),
    );
    expect(
      tester.getBottomLeft(find.byType(BottomSheet)).dy,
      lessThan(tester.getTopLeft(find.text('Customers').last).dy),
    );

    await _back(tester);
    expect(find.text('Add a lead'), findsNothing);
    expect(find.byType(CustomersScreen), findsOneWidget);

    await _back(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(platformCalls, isNot(contains('SystemNavigator.pop')));

    await _back(tester);
    expect(platformCalls, contains('SystemNavigator.pop'));
  });

  testWidgets('the payment sheet opens and its close button works', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tap(tester, find.text('Payments'));

    await _tap(tester, find.text('Record a payment'));
    expect(find.byType(BottomSheet), findsOneWidget);

    await _tap(tester, _button(AppIcons.close));
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('unbuilt actions say they are coming soon', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, find.text('Payments'));

    await tester.tap(_button(AppIcons.download));
    await tester.pump();
    expect(find.text('Coming soon'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('follows the system ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpApp(tester);

      final context = tester.element(find.byType(DashboardScreen));
      expect(Theme.of(context).brightness, brightness);
      expect(
        context.colors,
        brightness == Brightness.light ? AppColors.light : AppColors.dark,
      );
    });
  }
}
