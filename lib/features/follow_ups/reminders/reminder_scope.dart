import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/settings_store.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import 'reminder_service.dart';

/// Runs the reminders while [child] is on the tree: the dashboard, which
/// lives exactly as long as somebody is signed in.
class ReminderScope extends StatefulWidget {
  const ReminderScope({super.key, required this.onTap, required this.child});

  /// A reminder was tapped.
  final VoidCallback onTap;
  final Widget child;

  @override
  State<ReminderScope> createState() => _ReminderScopeState();
}

class _ReminderScopeState extends State<ReminderScope> {
  final _service = ReminderService.instance;
  late final AppLifecycleListener _lifecycle;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // The permission or the phone's time zone may have changed meanwhile.
    _lifecycle = AppLifecycleListener(onResume: _service.refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = context.l10n;
    if (_started) {
      _service.setLanguage(l10n);
      return;
    }
    _started = true;
    unawaited(
      _service.start(
        followUps: context.read<Repository<FollowUp>>(),
        contacts: context.read<Repository<Contact>>(),
        settings: context.read<SettingsStore>(),
        l10n: l10n,
        onTap: () {
          if (mounted) widget.onTap();
        },
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_service.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Says that reminders cannot show, only while that is the case.
class RemindersBlockedNotice extends StatelessWidget {
  const RemindersBlockedNotice({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: ReminderService.instance.blocked,
    builder: (context, blocked, _) => !blocked
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 16),
            child: AppCard(
              child: Row(
                children: [
                  const AppIcon(AppIcons.bell),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.l10n.remindersBlocked,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
  );
}
