import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent C replaces the contents and keeps the signature.
class QuotePreviewScreen extends StatelessWidget {
  const QuotePreviewScreen({super.key, required this.quote});

  final Quote quote;

  @override
  Widget build(BuildContext context) => ListView(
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
            child: PageHeader(eyebrow: 'QuickQuote', title: quote.title),
          ),
        ],
      ),
      const SizedBox(height: 16),
      AppCard(
        child: SummaryRow(
          label: 'Total',
          value: formatMoney(quote.totalCents, decimals: true),
        ),
      ),
      const EmptyState(message: 'The quote preview is built in task C1.'),
    ],
  );
}
