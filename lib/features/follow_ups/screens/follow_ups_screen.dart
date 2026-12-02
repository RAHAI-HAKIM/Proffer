import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/follow_ups_cubit.dart';
import '../widgets/follow_up_card.dart';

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
                const Expanded(
                  child: PageHeader(
                    eyebrow: 'Relationships',
                    title: 'Follow-ups',
                  ),
                ),
              ],
            ),
            if (state.loaded && state.openCount == 0)
              const EmptyState(message: 'No open follow-ups. All caught up.'),
            ...group('Overdue', state.overdue, overdue: true),
            ...group('Today', state.today),
            ...group('Upcoming', state.upcoming),
          ],
        );
      },
    ),
  );
}
