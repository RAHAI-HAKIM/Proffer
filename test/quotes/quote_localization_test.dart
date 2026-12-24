import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/settings_store.dart';
import 'package:proffer/features/export/quote_pdf_screen.dart';
import 'package:proffer/features/quotes/screens/quote_preview_screen.dart';

import '../support/test_support.dart';

void main() {
  testWidgets('quotation editor and preview are available in French', (
    tester,
  ) async {
    usePhone(tester);
    final services = await signedInTestServices();
    await services.settings.setLanguage(AppLanguage.french);
    await tester.pumpWidget(ProfferApp(services: services));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Devis').last);
    await tester.pumpAndSettle();
    expect(find.text('Nouveau devis'), findsOneWidget);
    await tester.tap(find.text('Nouveau devis'));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer le brouillon'), findsOneWidget);
    expect(find.text('Prestations'), findsWidgets);
    expect(find.text('Aperçu du devis'), findsOneWidget);

    await tester.tap(find.text('Aperçu du devis'));
    await tester.pumpAndSettle();
    expect(find.byType(QuotePreviewScreen), findsOneWidget);
    expect(find.text('Sous-total'), findsOneWidget);
    expect(find.textContaining('Émis le\n'), findsOneWidget);
    expect(find.text('Marquer comme envoyé'), findsOneWidget);

    await tester.tap(find.text('Partager le PDF'));
    await tester.pump();
    expect(find.byType(QuotePdfScreen), findsOneWidget);
  });
}
