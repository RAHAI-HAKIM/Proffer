import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../data/remote/sync_service.dart';
import '../../../features/notifications/push_service.dart';
import '../cubit/auth_cubit.dart';
import 'login_screen.dart';

/// Shows [signedIn] while somebody is signed in, the sign-in screen otherwise.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.signedIn});

  final Widget signedIn;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _hasHandledInitialState = false;
  bool? _lastSignedIn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _handleAuthState(context.read<AuthCubit>().state);
    });
  }

  void _handleAuthState(AuthState state) {
    if (state.isLoading) return;
    if (_hasHandledInitialState && _lastSignedIn == state.signedIn) return;
    if (!_hasHandledInitialState && !state.signedIn) {
      _hasHandledInitialState = true;
      _lastSignedIn = false;
      return;
    }
    _hasHandledInitialState = true;
    _lastSignedIn = state.signedIn;
    if (state.signedIn) {
      unawaited(_startServices(state.user!.uid));
    } else {
      unawaited(_stopServices());
    }
  }

  Future<void> _startServices(String uid) async {
    final sync = context.read<SyncService>();
    final push = context.read<PushService>();
    await sync.start(uid);
    await push.start(uid);
  }

  Future<void> _stopServices() async {
    final push = context.read<PushService>();
    final sync = context.read<SyncService>();
    final services = context.read<AppServices>();
    await push.stop();
    await sync.stop();
    await services.clearLocalData();
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthCubit, AuthState>(
    listenWhen: (before, after) =>
        before.isLoading != after.isLoading ||
        before.signedIn != after.signedIn,
    listener: (_, state) => _handleAuthState(state),
    child: BlocBuilder<AuthCubit, AuthState>(
      buildWhen: (before, after) =>
          before.isLoading != after.isLoading ||
          before.signedIn != after.signedIn,
      builder: (context, state) => state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: KeyedSubtree(
                key: ValueKey(state.signedIn),
                child: state.signedIn ? widget.signedIn : const LoginScreen(),
              ),
            ),
    ),
  );
}
