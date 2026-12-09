import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/invoice_cubit.dart';
import '../widgets/record_payment_sheet.dart';

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => InvoiceCubit(
      projectId: projectId,
      projects: context.read<Repository<Project>>(),
      contacts: context.read<Repository<Contact>>(),
      payments: context.read<Repository<Payment>>(),
    ),
    child: BlocBuilder<InvoiceCubit, InvoiceState>(
      builder: (context, state) {
        final l10n = context.l10n;
        if (!state.loaded) {
          return const Center(child: CircularProgressIndicator());
        }
        final invoice = state.invoice;
        if (invoice == null) {
          return Center(
            child: EmptyState(message: l10n.paymentsInvoiceMissing),
          );
        }
        final paidRatio = invoice.totalCents == 0
            ? 1.0
            : (invoice.paidCents / invoice.totalCents).clamp(0.0, 1.0);
        return ListView(
          key: ValueKey(projectId),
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
                  child: PageHeader(
                    eyebrow: l10n.paymentsInvoice,
                    title: invoice.project.title,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                children: [
                  SummaryRow(
                    label: l10n.paymentsTotal,
                    value: formatMoney(invoice.totalCents, decimals: true),
                  ),
                  const SizedBox(height: 12),
                  SummaryRow(
                    label: l10n.paymentsPaid,
                    value: formatMoney(invoice.paidCents, decimals: true),
                  ),
                  const SizedBox(height: 12),
                  SummaryRow(
                    label: l10n.paymentsRemaining,
                    value: formatMoney(invoice.remainingCents, decimals: true),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: paidRatio,
                      minHeight: 8,
                      backgroundColor: context.colors.surfaceMuted,
                      color: invoice.remainingCents == 0
                          ? context.colors.success
                          : context.colors.accent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PageHeader(
              eyebrow: l10n.paymentsInvoice,
              title: l10n.paymentsHistory,
            ),
            const SizedBox(height: 8),
            if (state.payments.isEmpty)
              EmptyState(message: l10n.paymentsNoHistory)
            else
              for (final payment in state.payments) ...[
                AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatMoney(payment.amountCents, decimals: true),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${formatDate(payment.date)} · ${_methodLabel(l10n, payment.method)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (payment.note != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                payment.note!,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        icon: AppIcon(
                          AppIcons.more,
                          size: 20,
                          color: context.colors.textMuted,
                        ),
                        onSelected: (value) {
                          if (value == 'delete') {
                            _confirmDelete(context, payment);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(l10n.paymentsDelete),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            if (invoice.remainingCents > 0) ...[
              const SizedBox(height: 8),
              PrimaryButton(
                label: l10n.paymentsRecord,
                icon: AppIcons.add,
                onPressed: () =>
                    showRecordPaymentSheet(context, projectId: projectId),
              ),
            ],
          ],
        );
      },
    ),
  );

  String _methodLabel(AppLocalizations l10n, PaymentMethod method) =>
      switch (method) {
        PaymentMethod.bankTransfer => l10n.paymentsMethodBankTransfer,
        PaymentMethod.cash => l10n.paymentsMethodCash,
        PaymentMethod.card => l10n.paymentsMethodCard,
        PaymentMethod.other => l10n.paymentsMethodOther,
      };

  Future<void> _confirmDelete(BuildContext context, Payment payment) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<InvoiceCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.paymentsDeleteConfirmTitle),
        content: Text(l10n.paymentsDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.paymentsCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.paymentsDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await cubit.deletePayment(payment.id);
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.paymentsPaymentDeleted)),
    );
  }
}
