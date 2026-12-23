import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../core/clock.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../l10n/l10n.dart';
import '../cubit/customers_cubit.dart';
import 'customer_labels.dart';

/// "company · service", skipping what is missing.
String _subtitle(String? company, String? detail) => [
  company,
  detail,
].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

class LeadCard extends StatelessWidget {
  const LeadCard({super.key, required this.row});

  final LeadRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final contact = row.contact;
    final highlight = row.highlight(AppClock.today);
    final urgent =
        highlight == LeadHighlight.dueToday ||
        highlight == LeadHighlight.overdue;
    final stage = contact.stage ?? LeadStage.newLead;
    final subtitle = _subtitle(contact.company, contact.service);

    final thirdLine = switch (highlight) {
      LeadHighlight.dueToday || LeadHighlight.overdue => Row(
        children: [
          AppIcon(AppIcons.clock, size: 16, color: colors.danger),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              highlight == LeadHighlight.dueToday
                  ? context.l10n.customersDueToday
                  : context.l10n.customersOverdue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(color: colors.danger),
            ),
          ),
        ],
      ),
      LeadHighlight.budget => _MutedLine(
        context.l10n.customersBudget(formatMoney(contact.budgetCents!)),
      ),
      LeadHighlight.added => _MutedLine(
        addedAgo(context.l10n, contact.createdAt),
      ),
    };

    return _ContactCardShell(
      contactId: contact.id,
      name: contact.name,
      chip: StatusChip(
        label: context.l10n.stage(stage),
        tone: stage == LeadStage.newLead ? ChipTone.lime : ChipTone.neutral,
      ),
      lines: [if (subtitle.isNotEmpty) _MutedLine(subtitle), thirdLine],
      trailing: urgent
          ? _FollowUpButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.followUps),
            )
          : null,
    );
  }
}

class ClientCard extends StatelessWidget {
  const ClientCard({super.key, required this.row});

  final ClientRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final contact = row.contact;
    final subtitle = _subtitle(
      contact.company,
      row.latestProject?.title ?? context.l10n.customersNoProjects,
    );
    final owes = row.outstandingCents > 0;

    return _ContactCardShell(
      contactId: contact.id,
      name: contact.name,
      lines: [
        _MutedLine(subtitle),
        Text(
          owes
              ? context.l10n.customersOutstanding(
                  formatMoney(row.outstandingCents),
                )
              : context.l10n.customersPaidUp,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelLarge?.copyWith(
            color: owes ? colors.warning : colors.success,
          ),
        ),
      ],
    );
  }
}

/// Avatar, name with an optional chip, a few lines and a trailing action
/// (a chevron when there is none).
class _ContactCardShell extends StatelessWidget {
  const _ContactCardShell({
    required this.contactId,
    required this.name,
    required this.lines,
    this.chip,
    this.trailing,
  });

  final String contactId;
  final String name;
  final Widget? chip;
  final List<Widget> lines;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      onTap: () =>
          Navigator.of(context)
              .pushNamed(AppRoutes.contactDetail, arguments: contactId),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          InitialsAvatar(name: name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A Wrap, so on a narrow phone the chip drops under the name
                // instead of cutting it to "Maya …" and splitting the chip.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(fontSize: 15),
                    ),
                    ?chip,
                  ],
                ),
                for (final line in lines) ...[const SizedBox(height: 3), line],
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing ??
              AppIcon(AppIcons.chevronRight, size: 20, color: colors.textMuted),
        ],
      ),
    );
  }
}

class _MutedLine extends StatelessWidget {
  const _MutedLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: context.colors.textMuted),
  );
}

/// The soft red "Follow up" button of a lead that needs attention.
class _FollowUpButton extends StatelessWidget {
  const _FollowUpButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.dangerBg,
      borderRadius: BorderRadius.circular(AppRadius.button),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(AppIcons.calendar, size: 18, color: colors.danger),
                const SizedBox(width: 6),
                Text(
                  context.l10n.customersFollowUpAction,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: colors.danger),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
