import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/quotes_cubit.dart';

class QuotesScreen extends StatelessWidget {
  const QuotesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => QuotesCubit(
      quotes: context.read<Repository<Quote>>(),
      contacts: context.read<Repository<Contact>>(),
    ),
    child: BlocBuilder<QuotesCubit, QuotesState>(
      builder: (context, state) {
        final l10n = context.l10n;
        final statusLabel = switch (state.filter) {
          QuoteFilter.drafts => l10n.quotesDrafts,
          QuoteFilter.sent => l10n.quotesSent,
          QuoteFilter.accepted => l10n.quotesAccepted,
        };
        return ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            PageHeader(
              eyebrow: 'QuickQuote',
              title: l10n.sectionQuotes,
              action: SecondaryButton(
                label: l10n.quotesNew,
                icon: AppIcons.add,
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.quoteEditor),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedToggle<QuoteFilter>(
              segments: {
                QuoteFilter.drafts: l10n.quotesDrafts,
                QuoteFilter.sent: l10n.quotesSent,
                QuoteFilter.accepted: l10n.quotesAccepted,
              },
              value: state.filter,
              onChanged: context.read<QuotesCubit>().setFilter,
              counts: {
                QuoteFilter.drafts: state.draftCount,
                QuoteFilter.sent: state.sentCount,
                QuoteFilter.accepted: state.acceptedCount,
              },
            ),
            const SizedBox(height: 12),
            if (state.visibleQuotes.isEmpty)
              EmptyState(message: l10n.quotesEmpty(statusLabel))
            else
              for (final quote in state.visibleQuotes) ...[
                _QuoteCard(
                  quote: quote,
                  contact: state.contactFor(quote.contactId),
                  onTap: () => Navigator.of(context).pushNamed(
                    quote.status == QuoteStatus.draft
                        ? AppRoutes.quoteEditor
                        : AppRoutes.quotePreview,
                    arguments: quote,
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    ),
  );
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({
    required this.quote,
    required this.contact,
    required this.onTap,
  });

  final Quote quote;
  final Contact? contact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, tone) = switch (quote.status) {
      QuoteStatus.draft => (l10n.quotesDrafts, ChipTone.neutral),
      QuoteStatus.sent => (l10n.quotesSent, ChipTone.warning),
      QuoteStatus.accepted => (l10n.quotesAccepted, ChipTone.success),
      QuoteStatus.rejected => (l10n.quotesRejected, ChipTone.danger),
    };
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  contact?.displayCompany ?? quote.contactId,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              StatusChip(label: label, tone: tone),
            ],
          ),
          const SizedBox(height: 6),
          Text(quote.title, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatDate(quote.issueDate),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                formatMoney(quote.totalCents, decimals: true),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
