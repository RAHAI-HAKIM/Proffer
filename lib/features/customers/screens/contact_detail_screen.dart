import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/money.dart';
import '../../../data/app_repositories.dart';
import '../../../domain/models.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../../follow_ups/cubit/follow_ups_cubit.dart';
import '../../follow_ups/widgets/follow_up_card.dart';
import '../../follow_ups/widgets/follow_up_sheet.dart';
import '../cubit/contact_detail_cubit.dart';
import '../widgets/add_contact_sheet.dart';
import '../widgets/contact_actions.dart';
import '../widgets/convert_sheet.dart';
import '../widgets/customer_labels.dart';

/// Everything about one lead or client: details, quotes and projects,
/// and the edit, delete and convert actions.
class ContactDetailScreen extends StatelessWidget {
  const ContactDetailScreen({super.key, required this.contactId});

  final String contactId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ContactDetailCubit(
      contactId: contactId,
      repositories: context.read<AppRepositories>(),
    ),
    child: const _ContactDetailView(),
  );
}

class _ContactDetailView extends StatelessWidget {
  const _ContactDetailView();

  Future<void> _delete(BuildContext context, Contact contact) async {
    final l10n = context.l10n;
    final cubit = context.read<ContactDetailCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await showAppSheet<bool>(
      context,
      title: l10n.customersDeleteTitle(contact.name),
      subtitle: l10n.customersDeleteMessage,
      builder: (sheetContext) => Row(
        children: [
          Expanded(
            child: SecondaryButton(
              label: l10n.customersCancel,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _DangerButton(
              label: l10n.customersDelete,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await cubit.delete();
    messenger.hideCurrentSnackBar();
    switch (result) {
      case DeleteResult.inUse:
        messenger.showSnackBar(SnackBar(content: Text(l10n.customersInUse)));
      case DeleteResult.deleted:
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.customersDeleted(contact.name))),
        );
    }
  }

  Future<void> _addFollowUp(BuildContext context, Contact contact) async {
    final cubit = context.read<ContactDetailCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final input = await showFollowUpSheet(context, contactName: contact.name);
    if (input == null) return;
    await cubit.addFollowUp(input.dueDate, input.note);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.followUpsAdded(shortDate(input.dueDate)))),
      );
  }

  Future<void> _reschedule(
    BuildContext context,
    Contact contact,
    FollowUp followUp,
  ) async {
    final cubit = context.read<ContactDetailCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final input = await showFollowUpSheet(
      context,
      contactName: contact.name,
      existing: followUp,
    );
    if (input == null) return;
    await cubit.rescheduleFollowUp(followUp, input.dueDate);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.followUpsRescheduled(shortDate(input.dueDate))),
        ),
      );
  }

  /// Asks for the first project, unless the lead already has one.
  Future<void> _convert(BuildContext context, Contact contact) async {
    final message = context.l10n.customersConverted(contact.name);
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<ContactDetailCubit>();
    if (cubit.state.projects.isNotEmpty) {
      await cubit.convertToClient();
    } else {
      final project = await showConvertSheet(context, contact);
      if (project == null) return;
      await cubit.convertToClient(project: project);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<ContactDetailCubit, ContactDetailState>(
      builder: (context, state) {
        final contact = state.contact;
        final backRow = Row(
          children: [
            IconSquareButton(
              icon: AppIcons.back,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PageHeader(
                eyebrow: l10n.customersDetailEyebrow,
                title: contact?.name ?? '',
              ),
            ),
          ],
        );

        if (!state.loaded) {
          return ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [backRow],
          );
        }
        if (contact == null) {
          return ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [
              backRow,
              EmptyState(message: l10n.customersNotFound),
            ],
          );
        }
        final isLead = contact.type == ContactType.lead;

        return ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            backRow,
            const SizedBox(height: 16),
            _SummaryCard(contact: contact, openFollowUps: state.openFollowUps),
            const SizedBox(height: 12),
            ContactActions(contact: contact),
            const SizedBox(height: 24),
            Text(l10n.customersDetailsTitle, style: textTheme.titleMedium),
            const SizedBox(height: 10),
            _DetailsCard(contact: contact),
            const SizedBox(height: 24),
            _SectionHeader(
              title: l10n.followUpsSectionTitle,
              action: SecondaryButton(
                label: l10n.followUpsAdd,
                icon: AppIcons.add,
                onPressed: () => _addFollowUp(context, contact),
              ),
            ),
            if (state.followUps.isEmpty)
              AppCard(child: EmptyState(message: l10n.followUpsNoneForContact)),
            for (final f in state.followUps)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FollowUpCard(
                  key: ValueKey(f.id),
                  row: FollowUpRow(followUp: f, contact: contact),
                  overdue: f.isOverdue(AppClock.today),
                  action: f.isDone
                      ? null
                      : FollowUpActions(
                          onReschedule: () => _reschedule(context, contact, f),
                          onDone: () => context
                              .read<ContactDetailCubit>()
                              .markFollowUpDone(f),
                        ),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              l10n.customersQuotesProjectsTitle,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            _QuotesProjectsCard(quotes: state.quotes, projects: state.projects),
            const SizedBox(height: 24),
            if (isLead) ...[
              PrimaryButton(
                label: l10n.customersConvert,
                icon: AppIcons.checkCircle,
                onPressed: () => _convert(context, contact),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: l10n.customersEdit,
                    onPressed: () =>
                        showAddContactSheet(context, existing: contact),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DangerButton(
                    label: l10n.customersDelete,
                    onPressed: () => _delete(context, contact),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// A section title with an optional button on the right.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        ?action,
      ],
    ),
  );
}

/// Avatar, type or stage chip, "company · service" and the date added.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.contact, required this.openFollowUps});

  final Contact contact;
  final int openFollowUps;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final isLead = contact.type == ContactType.lead;
    final stage = contact.stage ?? LeadStage.newLead;
    final subtitle = [
      contact.company,
      contact.service,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

    return AppCard(
      child: Row(
        children: [
          InitialsAvatar(name: contact.name, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusChip(
                      label: isLead
                          ? l10n.stage(stage)
                          : l10n.customersClientChip,
                      tone: !isLead
                          ? ChipTone.success
                          : stage == LeadStage.newLead
                          ? ChipTone.lime
                          : ChipTone.neutral,
                    ),
                    if (openFollowUps > 0)
                      StatusChip(
                        label: l10n.followUpsOpenCount(openFollowUps),
                        tone: ChipTone.warning,
                      ),
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  l10n.customersAddedOn(shortDate(contact.createdAt)),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label and value rows; empty fields are left out.
class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isLead = contact.type == ContactType.lead;
    final rows = <(String, String?)>[
      (l10n.customersFieldCompany, contact.company),
      (l10n.customersFieldEmail, contact.email),
      (l10n.customersFieldPhone, contact.phone),
      (l10n.customersFieldService, contact.service),
      if (isLead)
        (
          l10n.customersFieldBudget,
          contact.budgetCents == null
              ? null
              : formatMoney(contact.budgetCents!),
        ),
      if (isLead)
        (
          l10n.customersFieldPlannedStatus,
          contact.plannedStatus == null
              ? null
              : l10n.projectStatus(contact.plannedStatus!),
        ),
      (l10n.customersFieldNotes, contact.notes),
    ].where((r) => r.$2 != null && r.$2!.isNotEmpty).toList();

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed) ...[
            if (i > 0) const Divider(),
            _InfoRow(label: label, value: value!),
          ],
          if (rows.isEmpty) const _InfoRow(label: '', value: '—'),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label, value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(value, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _QuotesProjectsCard extends StatelessWidget {
  const _QuotesProjectsCard({required this.quotes, required this.projects});

  final List<Quote> quotes;
  final List<Project> projects;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (quotes.isEmpty && projects.isEmpty) {
      return AppCard(
        child: EmptyState(message: l10n.customersNoQuotesProjects),
      );
    }
    final rows = <Widget>[
      for (final q in quotes)
        _LinkedRow(
          icon: AppIcons.document,
          kind: l10n.customersQuoteKind,
          title: q.title,
          cents: q.totalCents,
          status: l10n.quoteStatus(q.status),
          tone: switch (q.status) {
            QuoteStatus.accepted => ChipTone.success,
            QuoteStatus.rejected => ChipTone.danger,
            QuoteStatus.sent => ChipTone.lime,
            QuoteStatus.draft => ChipTone.neutral,
          },
        ),
      for (final p in projects)
        _LinkedRow(
          icon: AppIcons.card,
          kind: l10n.customersProjectKind,
          title: p.title,
          cents: p.agreedPriceCents,
          status: l10n.projectStatus(p.status),
          tone: switch (p.status) {
            ProjectStatus.delivered => ChipTone.success,
            ProjectStatus.complicated => ChipTone.warning,
            ProjectStatus.cancelled => ChipTone.danger,
            _ => ChipTone.neutral,
          },
        ),
    ];
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            row,
          ],
        ],
      ),
    );
  }
}

class _LinkedRow extends StatelessWidget {
  const _LinkedRow({
    required this.icon,
    required this.kind,
    required this.title,
    required this.cents,
    required this.status,
    required this.tone,
  });

  final String icon, kind, title, status;
  final int cents;
  final ChipTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: AppIcon(icon, size: 18, color: colors.text),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                Text(
                  '$kind · ${formatMoney(cents)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusChip(label: status, tone: tone),
        ],
      ),
    );
  }
}

/// Soft red button for destructive actions.
class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.dangerBg,
        foregroundColor: colors.danger,
        minimumSize: const Size.square(AppSizes.minTapTarget),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
