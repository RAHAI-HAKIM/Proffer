import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../../customers/widgets/customer_labels.dart';
import '../cubit/follow_ups_cubit.dart';

/// Avatar, contact name, note, due date and an optional action.
class FollowUpCard extends StatelessWidget {
  const FollowUpCard({
    super.key,
    required this.row,
    this.overdue = false,
    this.action,
  });

  final FollowUpRow row;

  /// Shows the date in the danger colour.
  final bool overdue;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final f = row.followUp;
    final done = f.completedAt;
    // On narrow cards the actions go below the text, so the date fits.
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = action != null && constraints.maxWidth < 330;
          final content = Row(
            children: [
              InitialsAvatar(name: row.contact.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.contact.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(fontSize: 15),
                    ),
                    if (f.note case final note?)
                      Text(
                        note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        AppIcon(
                          done != null
                              ? AppIcons.checkCircle
                              : AppIcons.calendar,
                          size: 15,
                          color: overdue ? colors.danger : colors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            done != null
                                ? context.l10n.followUpsDoneOn(shortDate(done))
                                : context.l10n.followUpsDueOn(
                                    shortDate(f.dueDate),
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: overdue
                                ? textTheme.labelMedium?.copyWith(
                                    color: colors.danger,
                                  )
                                : textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (action != null && !stacked) ...[
                const SizedBox(width: 8),
                action!,
              ],
            ],
          );
          if (!stacked) return content;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [content, const SizedBox(height: 10), action!],
          );
        },
      ),
    );
  }
}

/// Reschedule and Done, for an open follow-up.
class FollowUpActions extends StatelessWidget {
  const FollowUpActions({
    super.key,
    required this.onReschedule,
    required this.onDone,
  });

  final VoidCallback onReschedule, onDone;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Tooltip(
        message: context.l10n.followUpsReschedule,
        child: IconSquareButton(
          icon: AppIcons.calendar,
          onPressed: onReschedule,
        ),
      ),
      const SizedBox(width: 8),
      SecondaryButton(
        label: context.l10n.followUpsMarkDone,
        icon: AppIcons.check,
        onPressed: onDone,
      ),
    ],
  );
}
