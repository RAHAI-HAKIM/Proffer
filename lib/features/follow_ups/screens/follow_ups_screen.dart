import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models.dart';
import '../../customers/widgets/customer_labels.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/follow_ups_cubit.dart';
import '../reminders/reminder_scope.dart';
import '../widgets/follow_up_card.dart';
import '../widgets/follow_up_sheet.dart';

/// Pushed screen: open follow-ups grouped by overdue, today and upcoming.
class FollowUpsScreen extends StatelessWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => FollowUpsCubit(
      followUps: context.read<Repository<FollowUp>>(),
      contacts: context.read<Repository<Contact>>(),
    ),
    child: BlocBuilder<FollowUpsCubit, FollowUpsState>(
      builder: (context, state) {
        final textTheme = Theme.of(context).textTheme;
        final l10n = context.l10n;

        Future<void> reschedule(FollowUpRow row) async {
          final cubit = context.read<FollowUpsCubit>();
          final messenger = ScaffoldMessenger.of(context);
          final l10n = context.l10n;
          final input = await showFollowUpSheet(
            context,
            contactName: row.contact.name,
            existing: row.followUp,
          );
          if (input == null) return;
          await cubit.reschedule(row.followUp, input.dueDate);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  l10n.followUpsRescheduled(shortDate(input.dueDate)),
                ),
              ),
            );
        }

        List<Widget> group(
          String title,
          List<FollowUpRow> rows, {
          bool overdue = false,
        }) => [
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('$title · ${rows.length}', style: textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FollowUpCard(
                  key: ValueKey(row.followUp.id),
                  row: row,
                  overdue: overdue,
                  action: row.followUp.isDone
                      ? null
                      : FollowUpActions(
                          onReschedule: () => reschedule(row),
                          onDone: () => context.read<FollowUpsCubit>().markDone(
                            row.followUp,
                          ),
                        ),
                ),
              ),
          ],
        ];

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
                  child: PageHeader(
                    eyebrow: l10n.followUpsEyebrow,
                    title: l10n.followUpsSectionTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedToggle<FollowUpTab>(
              segments: {
                FollowUpTab.open: l10n.followUpsOpenTab,
                FollowUpTab.completed: l10n.followUpsCompletedTab,
              },
              counts: {
                FollowUpTab.open: state.openCount,
                FollowUpTab.completed: state.completed.length,
              },
              value: state.tab,
              onChanged: context.read<FollowUpsCubit>().setTab,
            ),
            if (state.tab == FollowUpTab.open) ...[
              const RemindersBlockedNotice(),
              if (state.loaded && state.openCount == 0)
                EmptyState(message: l10n.followUpsAllCaughtUp),
              ...group(l10n.followUpsOverdue, state.overdue, overdue: true),
              ...group(l10n.followUpsToday, state.today),
              ...group(l10n.followUpsUpcoming, state.upcoming),
            ] else ...[
              if (state.loaded && state.completed.isEmpty)
                EmptyState(message: l10n.followUpsNothingCompleted),
              ...group(l10n.followUpsCompleted, state.completed),
            ],
          ],
        );
      },
    ),
  );
}
