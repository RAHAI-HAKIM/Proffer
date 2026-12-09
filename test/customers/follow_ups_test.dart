import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/features/follow_ups/screens/follow_ups_screen.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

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

void main() {
  setUpAll(_loadFonts);

  testWidgets('marking done moves it to Completed and lowers the dashboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
    await tester.pumpAndSettle();
    expect(find.text('1 overdue'), findsOneWidget);

    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.byType(FollowUpsScreen), findsOneWidget);
    expect(find.text('Overdue · 1'), findsOneWidget);

    // The first Done belongs to the overdue follow-up.
    await tester.tap(find.text('Done').first);
    await tester.pumpAndSettle();
    expect(find.text('Overdue · 1'), findsNothing);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Elias Torres'), findsOneWidget);
    expect(find.text('Done'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('None overdue'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
