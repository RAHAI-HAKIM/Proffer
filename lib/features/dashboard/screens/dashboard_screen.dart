import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent B replaces the contents and keeps the name.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSizes.pagePadding),
    children: [
      PageHeader(
        eyebrow: formatLongDate(AppClock.today),
        title: 'Good morning, Alex',
        action: IconSquareButton(
          icon: AppIcons.bell,
          badge: true,
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.followUps),
        ),
      ),
      const EmptyState(message: 'The dashboard is built in task B3.'),
    ],
  );
}
