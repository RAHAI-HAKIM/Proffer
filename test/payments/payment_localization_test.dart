import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/settings_store.dart';

import '../support/test_support.dart';

void main() {
  testWidgets('payments and record sheet are available in French', (
    tester,
  ) async {
    usePhone(tester);
    final services = await signedInTestServices();
    await services.settings.setLanguage(AppLanguage.french);
    await tester.pumpWidget(ProfferApp(services: services));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Paiements').last);
    await tester.pumpAndSettle();
    expect(find.text('Solde restant'), findsOneWidget);
    expect(find.text('Trésorerie'), findsOneWidget);
    expect(find.text('Impayés'), findsWidgets);

    final recordButton = find.text('Enregistrer un paiement').first;
    await tester.ensureVisible(recordButton);
    await tester.tap(recordButton);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('MONTANT REÇU'), findsOneWidget);
    expect(find.text('MODE DE PAIEMENT'), findsOneWidget);
    expect(find.text('Virement bancaire'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '0');
    await tester.pumpAndSettle();
    expect(find.text('Saisissez un montant supérieur à zéro'), findsOneWidget);
  });
}
