import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../widgets/record_payment_sheet.dart';

/// Placeholder: Agent C replaces the contents and keeps the name.
class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSizes.pagePadding),
    children: [
      PageHeader(
        eyebrow: 'PayTrack',
        title: 'Payments',
        action: IconSquareButton(
          icon: AppIcons.download,
          onPressed: () => showComingSoon(context),
        ),
      ),
      const EmptyState(message: 'Payment tracking is built in task C2.'),
      PrimaryButton(
        label: 'Record a payment',
        icon: AppIcons.add,
        onPressed: () => showRecordPaymentSheet(context),
      ),
    ],
  );
}
