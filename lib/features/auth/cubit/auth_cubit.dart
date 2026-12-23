import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../auth_service.dart';
import '../../../l10n/app_localizations.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = true,
    this.isSubmitting = false,
    this.error,
    this.notice,
  });

  final AuthUser? user;
  final bool isLoading;
  final bool isSubmitting;
  final AuthError? error;
  final AuthNotice? notice;

  bool get signedIn => user != null;
}

enum AuthNotice { passwordResetSent }

String? validateEmail(String? value, {AppLocalizations? l10n}) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return l10n?.authEmailRequired ?? 'Enter your email';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : l10n?.authInvalidEmail ?? 'Enter a valid email address';
}

String? validatePassword(
  String? value, {
  required bool forSignUp,
  AppLocalizations? l10n,
}) {
  final password = value ?? '';
  if (password.isEmpty) {
    return l10n?.authPasswordRequired ?? 'Enter your password';
  }
  if (forSignUp &&
      (password.length < 8 ||
          !RegExp(r'[A-Za-z]').hasMatch(password) ||
          !RegExp(r'\d').hasMatch(password))) {
    return l10n?.authPasswordRequirements ??
        'Use at least 8 characters, including a letter and a number';
  }
  return null;
}

String? validateName(String? value, {AppLocalizations? l10n}) =>
    (value ?? '').trim().isEmpty
    ? l10n?.authNameRequired ?? 'Enter your name'
    : null;

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._auth) : super(const AuthState()) {
    _subscription = _auth.user.listen(
      _handleUser,
      onError: (Object error) {
        emit(
          AuthState(
            user: state.user,
            isLoading: false,
            error: error is AuthFailure ? error.code : AuthError.unknown,
          ),
        );
      },
    );
  }

  final AuthService _auth;
  late final StreamSubscription<AuthUser?> _subscription;

  void _handleUser(AuthUser? user) {
    emit(
      AuthState(user: user, isLoading: false, isSubmitting: state.isSubmitting),
    );
  }

  Future<void> signIn({required String email, required String password}) =>
      _run(() => _auth.signIn(email: email, password: password));

  Future<void> signInWithGoogle() => _run(_auth.signInWithGoogle);

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _run(() => _auth.signUp(name: name, email: email, password: password));

  Future<void> resetPassword(String email) => _run(
    () => _auth.resetPassword(email),
    notice: AuthNotice.passwordResetSent,
  );

  Future<void> signOut() => _run(_auth.signOut);

  void clearFeedback() {
    if (state.error == null && state.notice == null) return;
    emit(
      AuthState(
        user: state.user,
        isLoading: state.isLoading,
        isSubmitting: state.isSubmitting,
      ),
    );
  }

  Future<void> _run(
    Future<void> Function() action, {
    AuthNotice? notice,
  }) async {
    emit(AuthState(user: state.user, isLoading: false, isSubmitting: true));
    try {
      await action();
      if (notice != null && !isClosed) {
        emit(AuthState(user: state.user, isLoading: false, notice: notice));
      }
    } on AuthFailure catch (failure) {
      if (!isClosed) {
        emit(
          AuthState(user: state.user, isLoading: false, error: failure.code),
        );
      }
    } finally {
      if (!isClosed && state.isSubmitting) {
        emit(
          AuthState(
            user: state.user,
            isLoading: false,
            error: state.error,
            notice: state.notice,
          ),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
