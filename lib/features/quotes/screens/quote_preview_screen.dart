import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../shared/widgets/widgets.dart';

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
        .showSnackBar(const SnackBar(content: Text('Quote marked as sent')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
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
                contact?.displayCompany ?? 'Client',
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
                      'Issued\n${formatDate(_quote.issueDate)}',
                      style: textTheme.bodySmall?.copyWith(color: colors.text),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Valid until\n${formatDate(_quote.validUntil)}',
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
                label: 'Subtotal',
                value: formatMoney(_quote.subtotalCents),
              ),
              const SizedBox(height: 8),
              SummaryRow(
                label: 'Discount',
                value: _quote.discountCents == 0
                    ? '—'
                    : formatMoney(_quote.discountCents),
              ),
              const Divider(height: 24),
              SummaryRow(
                label: 'Total',
                value: formatMoney(_quote.totalCents, decimals: true),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_quote.status != QuoteStatus.sent)
          PrimaryButton(label: 'Mark as sent', onPressed: _markSent)
        else
          StatusChip(label: 'Sent', tone: ChipTone.success),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Share PDF',
          icon: AppIcons.download,
          onPressed: () => showComingSoon(context),
        ),
      ],
    );
  }
}
