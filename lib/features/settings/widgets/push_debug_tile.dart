import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../../notifications/push_service.dart';

/// The device's push token with a copy button, to send a test message from
/// the Firebase console.
class PushDebugTile extends StatelessWidget {
  const PushDebugTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final token = context.read<PushService>().token;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.settingsPushNotifications),
                Text(
                  token == null
                      ? l10n.followUpsPushNoToken
                      : l10n.followUpsPushTokenLabel,
                  style: textTheme.bodySmall,
                ),
                if (token != null)
                  Text(
                    token,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: context.colors.text,
                    ),
                  ),
              ],
            ),
          ),
          if (token != null) ...[
            const SizedBox(width: 8),
            SecondaryButton(
              label: l10n.followUpsPushCopy,
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final copied = l10n.followUpsPushCopied;
                await Clipboard.setData(ClipboardData(text: token));
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(copied)));
              },
            ),
          ],
        ],
      ),
    );
  }
}
