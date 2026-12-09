import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';
import '../../../l10n/l10n.dart';
import '../cubit/auth_cubit.dart';

/// Sign in with a phone number, then the one-time code sent to it.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _code = TextEditingController();

  /// False while asking for the number, true while asking for the code.
  bool _codeSent = false;
  String? _codeError;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!_codeSent) {
      setState(() => _codeSent = true);
      return;
    }
    final signedIn = context.read<AuthCubit>().signIn(
      phone: _phone.text,
      code: _code.text,
    );
    if (!signedIn) {
      setState(() => _codeError = context.l10n.authIncorrectCode);
    }
  }

  void _changeNumber() => setState(() {
    _codeSent = false;
    _codeError = null;
    _code.clear();
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final overlay = Theme.of(context).brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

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
                    Text(
                      _codeSent ? l10n.authEnterCode : l10n.authWelcomeBack,
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _codeSent
                          ? l10n.authCodeDescription
                          : l10n.authPhoneDescription,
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
                          if (!_codeSent)
                            LabeledField(
                              label: l10n.authPhoneLabel,
                              controller: _phone,
                              hint: l10n.authPhoneHint,
                              keyboardType: TextInputType.phone,
                              validator: (value) =>
                                  validatePhone(value, l10n: l10n),
                            )
                          else ...[
                            _NumberCard(
                              phone: _phone.text.trim(),
                              onChange: _changeNumber,
                            ),
                            const SizedBox(height: 16),
                            LabeledField(
                              label: l10n.authCodeLabel,
                              controller: _code,
                              hint: l10n.authCodeHint,
                              keyboardType: TextInputType.number,
                              validator: (value) =>
                                  validateCode(value, l10n: l10n),
                              onChanged: (_) {
                                if (_codeError != null) {
                                  setState(() => _codeError = null);
                                }
                              },
                            ),
                            if (_codeError != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _codeError!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.danger,
                                ),
                              ),
                            ],
                          ],
                          const SizedBox(height: 20),
                          PrimaryButton(
                            label: _codeSent
                                ? l10n.authSignIn
                                : l10n.authSendCode,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _codeSent
                          ? l10n.authDemoCode(demoCode)
                          : l10n.authDemoCodeSent(demoCode),
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The wordmark, a short rule and the tagline, as on the cover of the design.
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

/// The number the code went to, with a way back to change it.
class _NumberCard extends StatelessWidget {
  const _NumberCard({required this.phone, required this.onChange});

  final String phone;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: AppIcon(AppIcons.phone, size: 20, color: colors.text),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.authCodeSentTo, style: textTheme.bodySmall),
                Text(
                  phone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: colors.text,
              textStyle: textTheme.labelLarge,
              minimumSize: const Size(0, AppSizes.minTapTarget),
            ),
            child: Text(context.l10n.authChangePhone),
          ),
        ],
      ),
    );
  }
}
