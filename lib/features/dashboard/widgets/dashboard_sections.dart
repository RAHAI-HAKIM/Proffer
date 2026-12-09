import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/money.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/dashboard_cubit.dart';

/// Rows inside one card, separated by dividers.
class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const Divider(indent: 16, endIndent: 16),
          child,
        ],
      ],
    ),
  );
}

/// Follow-ups that are overdue or due today.
class TodaysFocusCard extends StatelessWidget {
  const TodaysFocusCard({super.key, required this.items, required this.onOpen});

  final List<FocusItem> items;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return AppCard(
        child: EmptyState(message: context.l10n.dashboardNothingDueToday),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    final today = AppClock.today;
    return _RowsCard(
      children: [
        for (final item in items)
          InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  InitialsAvatar(name: item.contact.name, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.contact.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall,
                        ),
                        Text(
                          item.followUp.note ?? item.contact.displayCompany,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  item.followUp.isOverdue(today)
                      ? StatusChip(
                          label: context.l10n.dashboardOverdue,
                          tone: ChipTone.danger,
                        )
                      : StatusChip(
                          label: context.l10n.dashboardToday,
                          tone: ChipTone.warning,
                        ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The latest payments and new leads.
class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard({super.key, required this.items});

  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return AppCard(
        child: EmptyState(message: context.l10n.dashboardNoActivity),
      );
    }
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final dayFormat = DateFormat.MMMd();
    final l10n = context.l10n;
    return _RowsCard(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: item.kind == ActivityKind.payment
                        ? colors.successBg
                        : colors.purpleBg,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: AppIcon(
                    item.kind == ActivityKind.payment
                        ? AppIcons.card
                        : AppIcons.users,
                    size: 18,
                    color: item.kind == ActivityKind.payment
                        ? colors.success
                        : colors.purple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (item.kind) {
                          ActivityKind.payment => switch (item.name) {
                            final name? => l10n.dashboardPaymentFrom(name),
                            null => l10n.dashboardPaymentFromClient,
                          },
                          ActivityKind.newLead => l10n.dashboardNewLead(
                            item.name ?? '',
                          ),
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        [
                          if (item.subtitle.isNotEmpty) item.subtitle,
                          dayFormat.format(item.date),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (item.amountCents case final cents?) ...[
                  const SizedBox(width: 8),
                  Text(
                    '+${formatMoney(cents)}',
                    style: textTheme.labelLarge?.copyWith(
                      color: colors.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Add lead, New quote, Record payment.
class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    required this.onAddLead,
    required this.onNewQuote,
    required this.onRecordPayment,
  });

  final VoidCallback onAddLead, onNewQuote, onRecordPayment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    Widget action(String icon, String label, VoidCallback onTap, bool lime) =>
        Expanded(
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: lime ? colors.accent : colors.surfaceSoft,
                    borderRadius: BorderRadius.circular(AppRadius.button),
                  ),
                  child: AppIcon(
                    icon,
                    size: 20,
                    color: lime ? colors.onAccent : colors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          action(AppIcons.add, l10n.dashboardAddLead, onAddLead, true),
          const SizedBox(width: 10),
          action(AppIcons.document, l10n.dashboardNewQuote, onNewQuote, false),
          const SizedBox(width: 10),
          action(
            AppIcons.card,
            l10n.dashboardRecordPayment,
            onRecordPayment,
            false,
          ),
        ],
      ),
    );
  }
}
