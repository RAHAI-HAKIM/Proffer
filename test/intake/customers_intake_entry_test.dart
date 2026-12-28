import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/features/intake/screens/incoming_leads_screen.dart';

import '../support/test_support.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('the Customers lead segment opens public intake', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(ProfferApp(services: await signedInTestServices()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Customers').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Public intake'));
    await tester.pumpAndSettle();

    expect(find.byType(IncomingLeadsScreen), findsOneWidget);
    expect(find.text('Your public form'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
