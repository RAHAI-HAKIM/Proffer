import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/customers/contact_links.dart';
import 'package:proffer/features/customers/cubit/add_contact_cubit.dart';
import 'package:proffer/features/customers/widgets/contact_actions.dart';
import 'package:proffer/l10n/app_localizations.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

Contact _contact({String? phone, String? email, String? service}) => Contact(
  id: 'c',
  type: ContactType.lead,
  name: 'Maya Chen',
  phone: phone,
  email: email,
  service: service,
  createdAt: DateTime(2026, 6, 1),
  updatedAt: DateTime(2026, 6, 1),
);

Future<List<Uri>> _pump(
  WidgetTester tester,
  Contact contact, {
  bool opens = true,
}) async {
  final opened = <Uri>[];
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildAppTheme(Brightness.light),
      home: Scaffold(
        body: ContactActions(
          contact: contact,
          openLink: (uri) async {
            opened.add(uri);
            return opens;
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

bool _enabled(WidgetTester tester, String label) =>
    tester
        .widget<SecondaryButton>(find.widgetWithText(SecondaryButton, label))
        .onPressed !=
    null;

void main() {
  setUpAll(loadFonts);

  group('links', () {
    test('local numbers get the country code', () {
      const wa = 'https://wa.me/213666666666';
      for (final typed in [
        '0666666666',
        '0666 66 66 66',
        '+0666666666',
        '+213666666666',
        '+213 666 66 66 66',
        '00213666666666',
        '666666666',
      ]) {
        expect(whatsAppUri(typed).toString(), wa, reason: typed);
      }
      expect(
        internationalDigits('06 12 34 56 78', countryCode: '33'),
        '33612345678',
      );
      expect(internationalDigits('+1 (555) 010-0101'), '15550100101');
      expect(internationalDigits('  '), '');
      expect(internationalDigits(null), '');
    });

    test('calls always use the international form', () {
      expect(callUri('+1 555 010 0101').toString(), 'tel:+15550100101');
      expect(callUri('0555 12 34 56').toString(), 'tel:+213555123456');
      expect(callUri(''), isNull);
    });

    test('a new contact is saved with the international number', () {
      final records = buildContactRecords(
        const ContactDraft(
          type: ContactType.lead,
          name: 'Ana',
          phone: '0666 66 66 66',
        ),
        now: DateTime(2026, 6, 24),
      );
      expect(records.contact.phone, '+213 666 66 66 66');
    });

    test('typed numbers are saved with their country code', () {
      expect(normalizePhone('0666 66 66 66'), '+213 666 66 66 66');
      expect(normalizePhone('+0666 66 66 66'), '+213 666 66 66 66');
      expect(normalizePhone('00213 666 66 66 66'), '+213 666 66 66 66');
      expect(normalizePhone('+33 6 12 34 56 78'), '+33 6 12 34 56 78');
      expect(normalizePhone('  '), isNull);
    });

    test('email has the subject Proffer – service', () {
      expect(
        emailUri('maya@example.com', service: 'Website redesign').toString(),
        'mailto:maya@example.com?subject=Proffer%20%E2%80%93%20Website%20redesign',
      );
      expect(
        emailUri('maya@example.com').toString(),
        'mailto:maya@example.com?subject=Proffer',
      );
      expect(emailUri(' '), isNull);
    });

    test('WhatsApp goes to wa.me with digits only', () {
      expect(
        whatsAppUri('+1 555 010 0101').toString(),
        'https://wa.me/15550100101',
      );
      expect(whatsAppUri(null), isNull);
    });
  });

  testWidgets('buttons open the matching links', (tester) async {
    final opened = await _pump(
      tester,
      _contact(
        phone: '+1 555 010 0101',
        email: 'maya@example.com',
        service: 'Logo',
      ),
    );
    for (final label in ['Call', 'Email', 'WhatsApp']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(opened.map((u) => u.toString()), [
      'tel:+15550100101',
      'mailto:maya@example.com?subject=Proffer%20%E2%80%93%20Logo',
      'https://wa.me/15550100101',
    ]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('buttons are disabled when the field is empty', (tester) async {
    await _pump(tester, _contact(email: 'maya@example.com'));
    expect(_enabled(tester, 'Call'), isFalse);
    expect(_enabled(tester, 'WhatsApp'), isFalse);
    expect(_enabled(tester, 'Email'), isTrue);

    await _pump(tester, _contact(phone: '555 0101'));
    expect(_enabled(tester, 'Email'), isFalse);
    expect(_enabled(tester, 'Call'), isTrue);
  });

  testWidgets('a snackbar shows when nothing can open the link', (
    tester,
  ) async {
    await _pump(tester, _contact(phone: '555 0101'), opens: false);
    await tester.tap(find.text('Call'));
    await tester.pumpAndSettle();
    expect(find.text('No app on this phone can open this.'), findsOneWidget);
  });
}
