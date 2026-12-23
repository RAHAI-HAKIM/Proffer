import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';

/// One printed line of the quote.
typedef QuotePdfRow = ({
  String name,
  String quantity,
  String unitPrice,
  String amount,
});

/// Every text of the document, already translated and formatted, so the
/// figures can be checked without reading a PDF.
class QuotePdfContent {
  const QuotePdfContent({
    required this.title,
    required this.clientLines,
    required this.issued,
    required this.validUntil,
    required this.rows,
    required this.subtotal,
    required this.discount,
    required this.total,
  });

  factory QuotePdfContent.from(
    Quote quote,
    Contact? client,
    AppLocalizations l10n,
  ) {
    String money(int cents) => formatMoney(cents, decimals: true);
    final lines = [client?.company, client?.name, client?.email, client?.phone]
        .whereType<String>()
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    // A discount above the subtotal only takes the total down to zero.
    final discount = quote.subtotalCents - quote.totalCents;
    return QuotePdfContent(
      title: quote.title,
      clientLines: lines.isEmpty ? [l10n.quotesFallbackClient] : lines,
      issued: formatDate(quote.issueDate),
      validUntil: formatDate(quote.validUntil),
      rows: [
        for (final item in quote.items)
          (
            name: item.name,
            quantity: '${item.quantity}',
            unitPrice: money(item.unitPriceCents),
            amount: money(item.totalCents),
          ),
      ],
      subtotal: money(quote.subtotalCents),
      discount: discount == 0 ? null : money(-discount),
      total: money(quote.totalCents),
    );
  }

  final String title, issued, validUntil, subtotal, total;

  /// Company, name, email and phone; those the client has.
  final List<String> clientLines;
  final List<QuotePdfRow> rows;

  /// Null without a discount.
  final String? discount;
}

/// The app's own fonts, embedded so accents print everywhere.
class QuotePdfFonts {
  const QuotePdfFonts({
    required this.wordmark,
    required this.heading,
    required this.body,
    required this.bold,
  });

  static Future<QuotePdfFonts> load() async {
    Future<pw.Font> font(String file) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$file.ttf'));
    return QuotePdfFonts(
      wordmark: await font('CormorantGaramond-SemiBold'),
      heading: await font('Manrope-Bold'),
      body: await font('DMSans-Regular'),
      bold: await font('DMSans-Bold'),
    );
  }

  final pw.Font wordmark, heading, body, bold;
}

/// A file name without characters Android or Windows refuse.
String quotePdfFileName(Quote quote) {
  final name = quote.title
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final short = name.length > 60 ? name.substring(0, 60).trim() : name;
  return 'Proffer - ${short.isEmpty ? quote.id : short}.pdf';
}

/// The quote as an A4 PDF. Long quotes continue on the next pages.
Future<Uint8List> buildQuotePdf(
  QuotePdfContent content,
  AppLocalizations l10n,
  QuotePdfFonts fonts,
) {
  // Paper is always white, so these do not follow the app's theme.
  const ink = PdfColor.fromInt(0xFF17211B);
  const muted = PdfColor.fromInt(0xFF6B746E);
  const line = PdfColor.fromInt(0xFFE3E6E3);
  const brand = PdfColor.fromInt(0xFF2A3A2F);

  final small = pw.TextStyle(fontSize: 9, color: muted);
  final strong = pw.TextStyle(font: fonts.bold, fontSize: 10, color: ink);

  pw.Widget cell(
    String text, {
    pw.TextStyle? style,
    pw.TextAlign align = pw.TextAlign.left,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
    child: pw.Text(text, style: style, textAlign: align),
  );

  pw.Widget labelled(String label, String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(label, style: small),
      pw.SizedBox(height: 2),
      pw.Text(value, style: strong),
    ],
  );

  pw.Widget totalRow(String label, String value, {bool last = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: last ? strong : small),
            pw.Text(
              value,
              style: last
                  ? pw.TextStyle(font: fonts.heading, fontSize: 16, color: ink)
                  : strong,
            ),
          ],
        ),
      );

  final header = pw.TextStyle(
    font: fonts.bold,
    fontSize: 9,
    color: PdfColors.white,
  );
  const right = pw.TextAlign.right;

  final document = pw.Document(
    title: content.title,
    creator: 'Proffer',
    theme: pw.ThemeData.withFont(base: fonts.body, bold: fonts.bold).copyWith(
      defaultTextStyle: pw.TextStyle(
        font: fonts.body,
        fontSize: 10,
        color: ink,
      ),
    ),
  );
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(40),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          l10n.exportPageOf(context.pageNumber, context.pagesCount),
          style: small,
        ),
      ),
      build: (context) => [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'Proffer',
              style: pw.TextStyle(
                font: fonts.wordmark,
                fontSize: 30,
                color: brand,
              ),
            ),
            pw.Text(l10n.exportQuotation, style: small),
          ],
        ),
        pw.Divider(color: line, height: 24),
        pw.Text(
          content.title,
          style: pw.TextStyle(font: fonts.heading, fontSize: 20, color: ink),
        ),
        pw.SizedBox(height: 18),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 2,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(l10n.exportPreparedFor, style: small),
                  pw.SizedBox(height: 2),
                  for (final (i, text) in content.clientLines.indexed)
                    pw.Text(text, style: i == 0 ? strong : null),
                ],
              ),
            ),
            pw.Expanded(child: labelled(l10n.quotesIssued, content.issued)),
            pw.Expanded(
              child: labelled(l10n.quotesValidUntilLabel, content.validUntil),
            ),
          ],
        ),
        pw.SizedBox(height: 24),
        pw.Table(
          border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(color: line),
            bottom: pw.BorderSide(color: line),
          ),
          columnWidths: const {
            0: pw.FlexColumnWidth(5),
            1: pw.FlexColumnWidth(),
            2: pw.FlexColumnWidth(2),
            3: pw.FlexColumnWidth(2),
          },
          children: [
            pw.TableRow(
              repeat: true,
              decoration: const pw.BoxDecoration(color: brand),
              children: [
                cell(l10n.exportItem, style: header),
                cell(l10n.exportQuantity, style: header, align: right),
                cell(l10n.exportUnitPrice, style: header, align: right),
                cell(l10n.exportAmount, style: header, align: right),
              ],
            ),
            for (final row in content.rows)
              pw.TableRow(
                children: [
                  cell(row.name),
                  cell(row.quantity, align: right),
                  cell(row.unitPrice, align: right),
                  cell(row.amount, style: strong, align: right),
                ],
              ),
          ],
        ),
        if (content.rows.isEmpty) cell(l10n.exportNoItems, style: small),
        pw.SizedBox(height: 16),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 220,
            child: pw.Column(
              children: [
                totalRow(l10n.quotesSubtotal, content.subtotal),
                if (content.discount case final discount?)
                  totalRow(l10n.quotesDiscount, discount),
                pw.Divider(color: line, height: 10),
                totalRow(l10n.quotesTotal, content.total, last: true),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  return document.save();
}
