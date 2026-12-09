import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_card.dart';

class PushDebugTile extends StatelessWidget {
  const PushDebugTile({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.settingsPushNotifications),
        Text(
          context.l10n.comingSoon,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}
