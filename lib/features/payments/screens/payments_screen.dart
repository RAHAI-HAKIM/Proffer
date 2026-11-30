import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/payments_cubit.dart';
import '../widgets/record_payment_sheet.dart';

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => PaymentsCubit(
      projects: context.read<Repository<Project>>(),
      contacts: context.read<Repository<Contact>>(),
      payments: context.read<Repository<Payment>>(),
    ),
    child: BlocBuilder<PaymentsCubit, PaymentsState>(
      builder: (context, state) => ListView(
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
          const SizedBox(height: 16),
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Outstanding balance',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: context.colors.onHeroMuted),
                ),
                const SizedBox(height: 8),
                Text(
                  formatMoney(state.outstandingCents),
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(color: context.colors.onHero),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: 'Received',
                        value: formatMoney(state.collectedCents),
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: 'Pending',
                        value: formatMoney(state.pendingCents),
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: 'Overdue',
                        value: formatMoney(state.overdueCents),
                        danger: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Record a payment',
            icon: AppIcons.add,
            onPressed: () => showRecordPaymentSheet(context),
          ),
        ],
      ),
    ),
  );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    this.danger = false,
  });

  final String label;
  final String value;
  final bool danger;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.colors.onHeroMuted),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: danger ? context.colors.dotOverdue : context.colors.onHero,
        ),
      ),
    ],
  );
}
