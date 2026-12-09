import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../data/remote/sync_service.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';

class SyncStatusTile extends StatelessWidget {
  const SyncStatusTile({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.read<SyncService>();
    final l10n = context.l10n;
    return StreamBuilder<SyncStatus>(
      stream: service.status,
      initialData: const SyncStatus(state: SyncState.idle),
      builder: (context, snapshot) {
        final status = snapshot.data!;
        final label = switch (status.state) {
          SyncState.syncing => l10n.settingsSyncing,
          SyncState.offline => l10n.settingsSyncOffline,
          SyncState.error => l10n.settingsSyncError,
          SyncState.idle =>
            status.lastSynced == null
                ? l10n.settingsSyncReady
                : l10n.settingsSynced(formatDate(status.lastSynced!)),
        };
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.settingsSyncStatus),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              SecondaryButton(
                label: l10n.settingsSyncNow,
                onPressed: status.state == SyncState.syncing
                    ? null
                    : () => unawaited(service.syncNow()),
              ),
            ],
          ),
        );
      },
    );
  }
}
