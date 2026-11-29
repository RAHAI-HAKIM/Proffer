import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent B replaces the contents and keeps the name.
class FollowUpsScreen extends StatelessWidget {
  const FollowUpsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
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
            child: PageHeader(eyebrow: 'Relationships', title: 'Follow-ups'),
          ),
        ],
      ),
      const EmptyState(message: 'Follow-ups are built in task B4.'),
    ],
  );
}
