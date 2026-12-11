import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/features/auth/auth_service.dart';
import 'package:proffer/features/dashboard/widgets/greeting.dart';
import 'package:proffer/l10n/app_localizations.dart';

import '../support/test_support.dart';

final en = lookupAppLocalizations(const Locale('en'));
final fr = lookupAppLocalizations(const Locale('fr'));

DateTime _at(int hour) => DateTime(2026, 6, 24, hour);

void main() {
  test('each time of day has its greeting', () {
    expect(greeting(en, _at(4), 'Maya'), 'Good night, Maya');
    expect(greeting(en, _at(5), 'Maya'), 'Good morning, Maya');
    expect(greeting(en, _at(11), 'Maya'), 'Good morning, Maya');
    expect(greeting(en, _at(12), 'Maya'), 'Good afternoon, Maya');
    expect(greeting(en, _at(18), 'Maya'), 'Good evening, Maya');
    expect(greeting(en, _at(21), 'Maya'), 'Good evening, Maya');
    expect(greeting(en, _at(22), 'Maya'), 'Good night, Maya');
    expect(greeting(fr, _at(23), 'Maya'), 'Bonne nuit, Maya');
    expect(greeting(fr, _at(15), 'Maya'), 'Bon après-midi, Maya');
  });

  test('without a name the greeting stands alone', () {
    expect(greeting(en, _at(9), null), 'Good morning');
    expect(greeting(fr, _at(19), null), 'Bonsoir');
  });

  test('the name is the first name, else from the email', () {
    expect(
      greetingName(
        const AuthUser(uid: 'u', email: 'a@b.co', name: ' Maya Chen '),
      ),
      'Maya',
    );
    expect(
      greetingName(const AuthUser(uid: 'u', email: 'yacine.b@example.com')),
      'Yacine',
    );
    expect(
      greetingName(const AuthUser(uid: 'u', email: 'x@y.z', name: '  ')),
      'X',
    );
    expect(greetingName(null), isNull);
  });

  testWidgets('the dashboard greets the signed-in user', (tester) async {
    usePhone(tester);
    final services = await signedInTestServices();
    await tester.pumpWidget(ProfferApp(services: services));
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Demo'), findsOneWidget);
    expect(find.textContaining('Alex'), findsNothing);
  });
}
