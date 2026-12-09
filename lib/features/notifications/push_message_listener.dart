import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import 'push_service.dart';

/// Shows a message that arrives while the app is open as a snackbar. When
/// the message names a screen, "View" sends it down [PushService.openRoute].
///
/// Place it below the [ScaffoldMessenger], around the signed-in app.
class PushMessageListener extends StatefulWidget {
  const PushMessageListener({super.key, required this.child});

  final Widget child;

  @override
  State<PushMessageListener> createState() => _PushMessageListenerState();
}

class _PushMessageListenerState extends State<PushMessageListener> {
  StreamSubscription<PushMessage>? _sub;

  @override
  void initState() {
    super.initState();
    if (context.read<PushService>() case final ForegroundPush push) {
      _sub = push.foreground.listen((message) => _show(push, message));
    }
  }

  void _show(ForegroundPush push, PushMessage message) {
    if (!mounted) return;
    final l10n = context.l10n;
    final text = [
      message.title,
      message.body,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' — ');
    final route = message.route;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text.isEmpty ? l10n.followUpsPushNoTitle : text),
          action: route == null
              ? null
              : SnackBarAction(
                  label: l10n.followUpsPushView,
                  onPressed: () => push.open(route),
                ),
        ),
      );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
