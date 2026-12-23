import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../features/auth/auth_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n.dart';
import '../cubit/auth_cubit.dart';

enum _AuthMode { signIn, signUp, resetPassword }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _AuthMode _mode = _AuthMode.signIn;
  bool _passwordVisible = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<AuthCubit>().clearFeedback();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthCubit>();
    switch (_mode) {
      case _AuthMode.signIn:
        await auth.signIn(email: _email.text.trim(), password: _password.text);
      case _AuthMode.signUp:
        await auth.signUp(
          name: _name.text.trim(),
          email: _email.text.trim(),
          password: _password.text,
        );
      case _AuthMode.resetPassword:
        await auth.resetPassword(_email.text.trim());
    }
  }

  Future<void> _signInWithGoogle() async {
    context.read<AuthCubit>().clearFeedback();
    await context.read<AuthCubit>().signInWithGoogle();
  }

  void _setMode(_AuthMode mode) {
    context.read<AuthCubit>().clearFeedback();
    setState(() {
      _mode = mode;
      _passwordVisible = false;
    });
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, state) {
      final colors = context.colors;
      final textTheme = Theme.of(context).textTheme;
      final l10n = context.l10n;
      final overlay = Theme.of(context).brightness == Brightness.light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light;
      final errorText = state.error == null
          ? null
          : _authErrorText(l10n, state.error!);

      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: colors.background,
        ),
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.pagePadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 2 * AppSizes.pagePadding,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Brand(),
                      const SizedBox(height: 40),
                      Text(switch (_mode) {
                        _AuthMode.signIn => l10n.authWelcomeBack,
                        _AuthMode.signUp => l10n.authCreateAccount,
                        _AuthMode.resetPassword => l10n.authResetPassword,
                      }, style: textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text(
                        switch (_mode) {
                          _AuthMode.signIn => l10n.authSignInDescription,
                          _AuthMode.signUp => l10n.authSignUpDescription,
                          _AuthMode.resetPassword =>
                            l10n.authResetPasswordDescription,
                        },
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_mode == _AuthMode.signUp) ...[
                              _AuthField(
                                label: l10n.authNameLabel,
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                validator: (value) =>
                                    validateName(value, l10n: l10n),
                                onChanged: (_) =>
                                    context.read<AuthCubit>().clearFeedback(),
                              ),
                              const SizedBox(height: 16),
                            ],
                            _AuthField(
                              label: l10n.authEmailLabel,
                              controller: _email,
                              hint: l10n.authEmailHint,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: _mode == _AuthMode.resetPassword
                                  ? TextInputAction.done
                                  : TextInputAction.next,
                              validator: (value) =>
                                  validateEmail(value, l10n: l10n),
                              onChanged: (_) =>
                                  context.read<AuthCubit>().clearFeedback(),
                            ),
                            if (_mode != _AuthMode.resetPassword) ...[
                              const SizedBox(height: 16),
                              _AuthField(
                                label: l10n.authPasswordLabel,
                                controller: _password,
                                obscureText: !_passwordVisible,
                                textInputAction: TextInputAction.done,
                                validator: (value) => validatePassword(
                                  value,
                                  forSignUp: _mode == _AuthMode.signUp,
                                  l10n: l10n,
                                ),
                                onChanged: (_) =>
                                    context.read<AuthCubit>().clearFeedback(),
                                suffix: TextButton(
                                  onPressed: () => setState(
                                    () => _passwordVisible = !_passwordVisible,
                                  ),
                                  child: Text(
                                    _passwordVisible
                                        ? l10n.authHidePassword
                                        : l10n.authShowPassword,
                                  ),
                                ),
                              ),
                            ],
                            if (errorText != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                errorText,
                                key: const ValueKey('auth-error'),
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.danger,
                                ),
                              ),
                            ],
                            if (state.notice ==
                                AuthNotice.passwordResetSent) ...[
                              const SizedBox(height: 12),
                              Text(
                                l10n.authResetConfirmation,
                                key: const ValueKey('auth-notice'),
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.success,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            PrimaryButton(
                              label: switch (_mode) {
                                _AuthMode.signIn => l10n.authSignIn,
                                _AuthMode.signUp =>
                                  l10n.authCreateAccountButton,
                                _AuthMode.resetPassword =>
                                  l10n.authSendResetLink,
                              },
                              onPressed: state.isSubmitting ? null : _submit,
                            ),
                            if (_mode == _AuthMode.signIn) ...[
                              const SizedBox(height: 12),
                              SecondaryButton(
                                label: l10n.authContinueWithGoogle,
                                onPressed: state.isSubmitting
                                    ? null
                                    : _signInWithGoogle,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_mode == _AuthMode.signIn) ...[
                        TextButton(
                          onPressed: () => _setMode(_AuthMode.resetPassword),
                          child: Text(l10n.authForgotPassword),
                        ),
                        TextButton(
                          onPressed: () => _setMode(_AuthMode.signUp),
                          child: Text(l10n.authCreateAccount),
                        ),
                      ] else ...[
                        TextButton(
                          onPressed: () => _setMode(_AuthMode.signIn),
                          child: Text(l10n.authBackToSignIn),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

String _authErrorText(AppLocalizations l10n, AuthError error) =>
    switch (error) {
      AuthError.wrongCredentials => l10n.authWrongCredentials,
      AuthError.emailInUse => l10n.authEmailInUse,
      AuthError.weakPassword => l10n.authWeakPassword,
      AuthError.invalidEmail => l10n.authInvalidEmail,
      AuthError.tooManyRequests => l10n.authTooManyAttempts,
      AuthError.network => l10n.authNetworkError,
      AuthError.googleCancelled => l10n.authGoogleCancelled,
      AuthError.googleFailed => l10n.authGoogleFailed,
      AuthError.unknown => l10n.authUnknownError,
    };

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.obscureText = false,
    this.validator,
    this.onChanged,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      FieldLabel(label),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        textInputAction: textInputAction,
        obscureText: obscureText,
        autocorrect: false,
        enableSuggestions: !obscureText,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
      ),
    ],
  );
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        Text(
          'Proffer',
          style: TextStyle(
            fontFamily: AppFonts.wordmark,
            fontWeight: FontWeight.w600,
            fontSize: 56,
            height: 1.1,
            color: colors.text,
          ),
        ),
        const SizedBox(height: 12),
        Container(width: 28, height: 2, color: colors.text),
        const SizedBox(height: 12),
        Text(
          context.l10n.headerTagline,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}
