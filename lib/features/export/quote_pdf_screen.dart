import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../domain/models.dart';
import '../../domain/repository.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/widgets.dart';
import 'quote_pdf_document.dart';

/// Opens the PDF of [quote] with its Share and Print buttons, inside the
/// current tab. The only thing other features need from this folder.
Future<void> shareQuotePdf(BuildContext context, Quote quote) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Material(
          color: context.colors.background,
          child: QuotePdfScreen(quote: quote),
        ),
      ),
    );

/// What the screen needs from the phone; faked in tests.
class PdfOutput {
  const PdfOutput();

  Future<void> share(Uint8List bytes, String fileName, String subject) =>
      Printing.sharePdf(bytes: bytes, filename: fileName, subject: subject);

  Future<void> print(Uint8List bytes, String fileName) =>
      Printing.layoutPdf(onLayout: (_) => bytes, name: fileName);

  Widget preview(Uint8List bytes, {required Widget unavailable}) =>
      PdfPreviewCustom(
        build: (_) => bytes,
        padding: EdgeInsets.zero,
        previewPageMargin: const EdgeInsets.only(bottom: 12),
        scrollViewDecoration: const BoxDecoration(),
        onError: (_, _) => unavailable,
      );
}

class QuotePdfScreen extends StatefulWidget {
  const QuotePdfScreen({
    super.key,
    required this.quote,
    this.output = const PdfOutput(),
  });

  final Quote quote;
  final PdfOutput output;

  @override
  State<QuotePdfScreen> createState() => _QuotePdfScreenState();
}

class _QuotePdfScreenState extends State<QuotePdfScreen> {
  Future<Uint8List>? _document;
  Locale? _locale;

  /// Share or print is opening; stops a second tap.
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The document is in the app's language, so it follows a change of it.
    final locale = Localizations.localeOf(context);
    if (locale == _locale) return;
    _locale = locale;
    _document = _build();
  }

  Future<Uint8List> _build() async {
    final l10n = context.l10n;
    final client = await context.read<Repository<Contact>>().getById(
      widget.quote.contactId,
    );
    return buildQuotePdf(
      QuotePdfContent.from(widget.quote, client, l10n),
      l10n,
      await QuotePdfFonts.load(),
    );
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } on Object catch (error) {
      debugPrint('PDF: $error');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fileName = quotePdfFileName(widget.quote);
    return Padding(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconSquareButton(
                icon: AppIcons.back,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PageHeader(
                  eyebrow: l10n.exportPreviewTitle,
                  title: widget.quote.title,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: FutureBuilder<Uint8List>(
              future: _document,
              builder: (context, snapshot) {
                final bytes = snapshot.data;
                final unavailable = Center(
                  child: EmptyState(message: l10n.exportPreviewFailed),
                );
                if (bytes == null && !snapshot.hasError) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: bytes == null
                          ? unavailable
                          : widget.output.preview(
                              bytes,
                              unavailable: unavailable,
                            ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: l10n.exportShare,
                      icon: AppIcons.download,
                      onPressed: () => _run(
                        () async => widget.output.share(
                          await _document!,
                          fileName,
                          widget.quote.title,
                        ),
                        l10n.exportShareFailed,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SecondaryButton(
                      label: l10n.exportPrint,
                      icon: AppIcons.document,
                      onPressed: () => _run(
                        () async =>
                            widget.output.print(await _document!, fileName),
                        l10n.exportPrintFailed,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
