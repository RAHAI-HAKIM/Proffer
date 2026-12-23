import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/data/in_memory_repository.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/domain/repository.dart';
import 'package:proffer/features/export/quote_pdf_screen.dart';
import 'package:proffer/l10n/app_localizations.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

class _FakeOutput extends PdfOutput {
  _FakeOutput({this.fail = false});

  final bool fail;
  final calls = <String>[];

  Future<void> _call(String name, Uint8List bytes, String file) async {
    calls.add('$name $file ${String.fromCharCodes(bytes.take(4))}');
    if (fail) throw Exception('nothing to handle it');
  }

  @override
  Future<void> share(Uint8List bytes, String fileName, String subject) =>
      _call('share', bytes, fileName);

  @override
  Future<void> print(Uint8List bytes, String fileName) =>
      _call('print', bytes, fileName);

  @override
  Widget preview(Uint8List bytes, {required Widget unavailable}) =>
      fail ? unavailable : const Text('the pages');
}

void main() {
  setUpAll(loadFonts);
  final quote = SeedData.quotes.first;

  Future<void> open(
    WidgetTester tester,
    PdfOutput output, {
    String language = 'en',
  }) async {
    usePhone(tester, small: true);
    await tester.pumpWidget(
      RepositoryProvider<Repository<Contact>>.value(
        value: InMemoryRepository<Contact>(SeedData.contacts),
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          locale: Locale(language),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: QuotePdfScreen(quote: quote, output: output),
          ),
        ),
      ),
    );
    // Loading the fonts and writing the PDF is real work, outside the
    // test's fake time.
    for (
      var i = 0;
      i < 50 && find.byType(PrimaryButton).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  testWidgets('previews, shares and prints the quote', (tester) async {
    final output = _FakeOutput();
    await open(tester, output);
    expect(find.text('the pages'), findsOneWidget);
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Print'));
    await tester.pumpAndSettle();
    final file = 'Proffer - ${quote.title}.pdf';
    expect(output.calls, ['share $file %PDF', 'print $file %PDF']);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('says so when the phone cannot share or print', (tester) async {
    await open(tester, _FakeOutput(fail: true), language: 'fr');
    expect(find.textContaining('L’aperçu'), findsOneWidget);
    await tester.tap(find.text('Partager'));
    await tester.pumpAndSettle();
    expect(
      find.text('Impossible de partager le PDF sur cet appareil'),
      findsOneWidget,
    );
    await tester.tap(find.text('Imprimer'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
