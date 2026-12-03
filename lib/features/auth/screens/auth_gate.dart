import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/auth_cubit.dart';
import 'login_screen.dart';

/// Shows [signedIn] while somebody is signed in, the sign-in screen otherwise.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.signedIn});

  final Widget signedIn;

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    buildWhen: (before, after) => before.signedIn != after.signedIn,
    builder: (context, state) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: KeyedSubtree(
        key: ValueKey(state.signedIn),
        child: state.signedIn ? signedIn : const LoginScreen(),
      ),
    ),
  );
}
