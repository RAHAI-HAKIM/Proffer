// The figures on the PDF are the quote's own, and any quote makes a document.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/data/seed_data.dart';
import 'package:proffer/domain/models.dart';
import 'package:proffer/features/export/quote_pdf_document.dart';
import 'package:proffer/l10n/app_localizations.dart';

final en = lookupAppLocalizations(const Locale('en'));
final fr = lookupAppLocalizations(const Locale('fr'));

Quote _quote({
  String title = 'Brand identity',
  List<LineItem>? items,
  int discountCents = 0,
}) => Quote(
  id: 'q1',
  contactId: 'l02',
  title: title,
  issueDate: DateTime(2026, 6, 18),
  validUntil: DateTime(2026, 7, 2),
  discountCents: discountCents,
  items:
      items ??
      const [
        LineItem(id: 'a', name: 'Logo', quantity: 3, unitPriceCents: 33333),
        LineItem(id: 'b', name: 'Guide', quantity: 1, unitPriceCents: 120050),
      ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final client = SeedData.contacts.firstWhere((c) => c.id == 'l02');
  late QuotePdfFonts fonts;
  setUpAll(() async => fonts = await QuotePdfFonts.load());

  Future<String> pdf(Quote quote, {Contact? contact}) async {
    final bytes = await buildQuotePdf(
      QuotePdfContent.from(quote, contact, en),
      en,
      fonts,
    );
    return latin1.decode(bytes);
  }

  int pages(String document) =>
      RegExp(r'/Type\s*/Page[^s]').allMatches(document).length;

  test('item totals, discount and total', () {
    final c = QuotePdfContent.from(_quote(discountCents: 10049), client, en);
    expect(c.rows.map((r) => r.amount), [r'$999.99', r'$1,200.50']);
    expect(c.rows.first.quantity, '3');
    expect(c.rows.first.unitPrice, r'$333.33');
    expect(c.subtotal, r'$2,200.49');
    expect(c.discount, r'-$100.49');
    expect(c.total, r'$2,100.00');
    expect(c.issued, 'Jun 18, 2026');
    expect(c.validUntil, 'Jul 02, 2026');
    expect(c.clientLines, contains(client.name));
  });

  test('no discount shows no discount line', () {
    expect(QuotePdfContent.from(_quote(), client, en).discount, isNull);
  });

  test('a discount above the subtotal still adds up to zero', () {
    final c = QuotePdfContent.from(_quote(discountCents: 9999999), client, en);
    expect(c.discount, r'-$2,200.49');
    expect(c.total, r'$0.00');
  });

  test('a missing client falls back to the translated word', () {
    final c = QuotePdfContent.from(_quote(), null, fr);
    expect(c.clientLines, [fr.quotesFallbackClient]);
  });

  test('makes a valid PDF', () async {
    final document = await pdf(_quote(discountCents: 10049), contact: client);
    expect(document, startsWith('%PDF-'));
    expect(document.trimRight(), endsWith('%%EOF'));
    expect(pages(document), 1);
  });

  test('a quote with no items is still a valid document', () async {
    final document = await pdf(_quote(items: const []));
    expect(document, startsWith('%PDF-'));
    expect(pages(document), 1);
  });

  test('a long quote continues on more pages', () async {
    final document = await pdf(
      _quote(
        items: [
          for (var i = 0; i < 60; i++)
            LineItem(
              id: '$i',
              name: 'Étape $i',
              quantity: 1,
              unitPriceCents: 100,
            ),
        ],
      ),
    );
    expect(pages(document), greaterThan(1));
  });

  test('letters the fonts do not have do not stop the document', () async {
    final document = await pdf(_quote(title: 'تصميم شعار 🎨'));
    expect(document, startsWith('%PDF-'));
  });

  test('file names keep only safe characters', () {
    expect(
      quotePdfFileName(_quote(title: r'Site / app: "v2"?')),
      'Proffer - Site app v2.pdf',
    );
    expect(quotePdfFileName(_quote(title: '  ')), 'Proffer - q1.pdf');
  });
}
