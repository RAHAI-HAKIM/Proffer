import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../core/dates.dart';
import '../../../core/clock.dart';
import '../../../core/money.dart';
import '../../../domain/calculations.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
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
            title: context.l10n.paymentsTitle,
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.paymentsOutstandingBalance,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: context.colors.onHeroMuted),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: context.colors.heroChip,
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Text(
                        context.l10n.paymentsInvoiceCount(
                          state.openInvoices.length,
                        ),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.colors.onHero,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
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
                        label: context.l10n.paymentsReceived,
                        value: formatMoney(state.collectedCents),
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: context.l10n.paymentsPending,
                        value: formatMoney(state.pendingCents),
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: context.l10n.paymentsOverdue,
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
          AppCard(
            onTap: () => showRecordPaymentSheet(context),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.paymentsRecord,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.paymentsRecordSubtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                AppIcon(
                  AppIcons.arrowRight,
                  size: 20,
                  color: context.colors.textMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.paymentsCashFlow,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.paymentsLastSixMonths,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Text(
                  formatMoney(
                    state.cashFlowCents.fold(0, (sum, cents) => sum + cents),
                  ),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                _CashFlowChart(values: state.cashFlowCents),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SegmentedToggle<PaymentFilter>(
            segments: {
              PaymentFilter.all: context.l10n.paymentsAll,
              PaymentFilter.unpaid: context.l10n.paymentsUnpaidFilter,
              PaymentFilter.paid: context.l10n.paymentsPaidFilter,
            },
            value: state.filter,
            onChanged: context.read<PaymentsCubit>().setFilter,
            counts: {
              PaymentFilter.all: state.invoices.length,
              PaymentFilter.unpaid: state.openInvoices.length,
              PaymentFilter.paid:
                  state.invoices.length - state.openInvoices.length,
            },
          ),
          const SizedBox(height: 12),
          if (state.visibleInvoices.isEmpty)
            EmptyState(message: context.l10n.paymentsNoMatchingInvoices)
          else
            for (final invoice in state.visibleInvoices) ...[
              _InvoiceCard(invoice: invoice),
              const SizedBox(height: 12),
            ],
          PrimaryButton(
            label: context.l10n.paymentsRecord,
            icon: AppIcons.add,
            onPressed: () => showRecordPaymentSheet(context),
          ),
        ],
      ),
    ),
  );
}

class _CashFlowChart extends StatelessWidget {
  const _CashFlowChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final maxValue = values.fold<int>(
      1,
      (maximum, value) => value > maximum ? value : maximum,
    );
    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var index = 0; index < values.length; index++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0 : 3,
                  right: index == values.length - 1 ? 0 : 3,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: values[index] / maxValue,
                          widthFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: index == values.length - 1
                                  ? colors.accent
                                  : colors.chartBar,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatMonthShort(
                        DateTime(
                          AppClock.today.year,
                          AppClock.today.month - 5 + index,
                        ),
                      ),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(letterSpacing: 0),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final paidRatio = invoice.totalCents == 0
        ? 1.0
        : (invoice.paidCents / invoice.totalCents).clamp(0.0, 1.0);
    final overdue = invoice.isOverdue(AppClock.today);
    final (tone, statusLabel) = overdue
        ? (ChipTone.danger, context.l10n.paymentsOverdue)
        : invoice.status == PaymentStatus.paid
        ? (ChipTone.success, context.l10n.paymentsPaidFilter)
        : invoice.status == PaymentStatus.partiallyPaid
        ? (ChipTone.warning, context.l10n.paymentsPartiallyPaid)
        : (ChipTone.neutral, context.l10n.paymentsUnpaidStatus);

    return AppCard(
      onTap: () =>
          Navigator.of(context)
              .pushNamed(AppRoutes.invoice, arguments: invoice.project.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: invoice.contact.displayCompany),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.contact.displayCompany,
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(invoice.project.title, style: textTheme.bodySmall),
                  ],
                ),
              ),
              Text(
                formatMoney(invoice.totalCents),
                style: textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: paidRatio,
              minHeight: 6,
              backgroundColor: colors.surfaceMuted,
              color: invoice.remainingCents == 0
                  ? colors.success
                  : colors.accent,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              StatusChip(label: statusLabel, tone: tone),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  invoice.remainingCents == 0
                      ? context.l10n.paymentsPaidUp
                      : context.l10n.paymentsRemainingAmount(
                          formatMoney(invoice.remainingCents),
                        ),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: overdue ? colors.danger : colors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
