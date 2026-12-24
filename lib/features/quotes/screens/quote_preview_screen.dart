import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/ids.dart';
import '../../../core/money.dart';
import '../../../domain/accept_quote.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../../export/quote_pdf_screen.dart';

/// Placeholder: Agent C replaces the contents and keeps the signature.
class QuotePreviewScreen extends StatefulWidget {
  const QuotePreviewScreen({super.key, required this.quote});

  final Quote quote;

  @override
  State<QuotePreviewScreen> createState() => _QuotePreviewScreenState();
}

class _QuotePreviewScreenState extends State<QuotePreviewScreen> {
  late Quote _quote;
  Contact? _contact;

  @override
  void initState() {
    super.initState();
    _quote = widget.quote;
    _loadContact();
  }

  Future<void> _loadContact() async {
    final contacts = await context.read<Repository<Contact>>().getAll();
    if (!mounted) return;
    setState(() {
      for (final contact in contacts) {
        if (contact.id == _quote.contactId) {
          _contact = contact;
          break;
        }
      }
    });
  }

  Future<void> _markSent() async {
    final sent = _quote.copyWith(status: QuoteStatus.sent);
    await context.read<Repository<Quote>>().save(sent);
    if (!mounted) return;
    setState(() => _quote = sent);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.quotesMarkedSent)));
  }

  Future<void> _accept() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final contactRepository = context.read<Repository<Contact>>();
    final projectRepository = context.read<Repository<Project>>();
    final quoteRepository = context.read<Repository<Quote>>();
    final contact = await contactRepository.getById(_quote.contactId);
    if (contact == null) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.quotesContactMissing)),
      );
      return;
    }
    if (!mounted) return;
    final acceptance = acceptQuote(
      quote: _quote,
      contact: contact,
      existingProjects: await projectRepository.getAll(),
      projectId: newId(),
      createdAt: AppClock.today,
    );
    if (!mounted) return;
    if (acceptance.project case final project?) {
      await projectRepository.save(project);
    }
    await contactRepository.save(acceptance.contact);
    await quoteRepository.save(acceptance.quote);
    if (!mounted) return;
    setState(() => _quote = acceptance.quote);
    messenger.showSnackBar(SnackBar(content: Text(l10n.quotesAcceptedMessage)));
  }

  Future<void> _reject() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final quoteRepository = context.read<Repository<Quote>>();
    final rejected = _quote.copyWith(status: QuoteStatus.rejected);
    await quoteRepository.save(rejected);
    if (!mounted) return;
    setState(() => _quote = rejected);
    messenger.showSnackBar(SnackBar(content: Text(l10n.quotesRejectedMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final contact = _contact;
    return ListView(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      children: [
        Row(
          children: [
            IconSquareButton(
              icon: AppIcons.back,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PageHeader(eyebrow: 'QuickQuote', title: _quote.title),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Proffer',
                style: textTheme.headlineSmall?.copyWith(
                  fontFamily: AppFonts.wordmark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                contact?.displayCompany ?? l10n.quotesFallbackClient,
                style: textTheme.titleMedium,
              ),
              if (contact?.email != null) ...[
                const SizedBox(height: 4),
                Text(contact!.email!, style: textTheme.bodySmall),
              ],
              const SizedBox(height: 20),
              Text(_quote.title, style: textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.quotesIssued}\n${formatDate(_quote.issueDate)}',
                      style: textTheme.bodySmall?.copyWith(color: colors.text),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${l10n.quotesValidUntilLabel}\n${formatDate(_quote.validUntil)}',
                      style: textTheme.bodySmall?.copyWith(color: colors.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              for (var index = 0; index < _quote.items.length; index++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          '${index + 1}. ${_quote.items[index].name}',
                          style: textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${_quote.items[index].quantity} × ${formatMoney(_quote.items[index].unitPriceCents)}',
                            style: textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatMoney(
                              _quote.items[index].totalCents,
                              decimals: true,
                            ),
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(),
              ],
              const SizedBox(height: 8),
              SummaryRow(
                label: l10n.quotesSubtotal,
                value: formatMoney(_quote.subtotalCents),
              ),
              const SizedBox(height: 8),
              SummaryRow(
                label: l10n.quotesDiscount,
                value: _quote.discountCents == 0
                    ? '—'
                    : formatMoney(_quote.discountCents),
              ),
              const Divider(height: 24),
              SummaryRow(
                label: l10n.quotesTotal,
                value: formatMoney(_quote.totalCents, decimals: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_quote.status == QuoteStatus.draft)
          PrimaryButton(label: l10n.quotesMarkSent, onPressed: _markSent)
        else if (_quote.status == QuoteStatus.sent) ...[
          PrimaryButton(label: context.l10n.quotesAccept, onPressed: _accept),
          const SizedBox(height: 8),
          SecondaryButton(label: context.l10n.quotesReject, onPressed: _reject),
        ] else
          StatusChip(
            label: _quote.status == QuoteStatus.accepted
                ? context.l10n.quotesAccepted
                : context.l10n.quotesRejected,
            tone: _quote.status == QuoteStatus.accepted
                ? ChipTone.success
                : ChipTone.danger,
          ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: l10n.quotesSharePdf,
          icon: AppIcons.download,
          onPressed: () => shareQuotePdf(context, _quote),
        ),
      ],
    );
  }
}
