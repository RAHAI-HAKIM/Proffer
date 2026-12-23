// Email authentication: validation, cubit state and the sign-in flows.
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/features/auth/auth_service.dart';
import 'package:proffer/features/auth/cubit/auth_cubit.dart';
import 'package:proffer/features/auth/screens/login_screen.dart';
import 'package:proffer/l10n/app_localizations.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

Future<AuthCubit> _pumpLogin(
  WidgetTester tester, {
  bool small = false,
  FakeAuthService? service,
}) async {
  usePhone(tester, small: small);
  final cubit = AuthCubit(service ?? FakeAuthService());
  addTearDown(cubit.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        home: const LoginScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cubit;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enter(
  WidgetTester tester,
  int index,
  String text, {
  bool settle = true,
}) async {
  await tester.enterText(find.byType(TextFormField).at(index), text);
  if (settle) await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  group('validation', () {
    test('email and password rules reject invalid input', () {
      expect(validateEmail(''), 'Enter your email');
      expect(validateEmail('not-an-email'), 'Enter a valid email address');
      expect(validateEmail('name@example.com'), isNull);
      expect(validatePassword('', forSignUp: false), 'Enter your password');
      expect(validatePassword('x', forSignUp: false), isNull);
      expect(validatePassword('short1', forSignUp: true), isNotNull);
      expect(validatePassword('password', forSignUp: true), isNotNull);
      expect(validatePassword('password1', forSignUp: true), isNull);
      expect(validateName('  '), 'Enter your name');
      expect(validateName('Ada Example'), isNull);
    });
  });

  group('AuthCubit', () {
    test('restores auth state from the service stream', () async {
      final service = FakeAuthService();
      await service.signIn(email: testAuthEmail, password: testAuthPassword);
      final cubit = AuthCubit(service);
      addTearDown(cubit.close);

      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.user?.email, testAuthEmail);
      expect(cubit.state.signedIn, isTrue);
    });

    test(
      'signs in, creates an account, resets a password and signs out',
      () async {
        final service = FakeAuthService();
        final cubit = AuthCubit(service);
        addTearDown(cubit.close);
        await Future<void>.delayed(Duration.zero);

        await cubit.signIn(email: testAuthEmail, password: testAuthPassword);
        expect(cubit.state.user?.email, testAuthEmail);

        await cubit.signOut();
        expect(cubit.state.signedIn, isFalse);

        await cubit.signUp(
          name: 'Ada Example',
          email: 'ada@example.com',
          password: testAuthPassword,
        );
        expect(cubit.state.user?.name, 'Ada Example');

        await cubit.signOut();
        await cubit.resetPassword(testAuthEmail);
        expect(cubit.state.notice, AuthNotice.passwordResetSent);
      },
    );

    test('maps invalid credentials to an explicit auth error', () async {
      final cubit = AuthCubit(FakeAuthService());
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);

      await cubit.signIn(email: testAuthEmail, password: 'wrong-password');
      expect(cubit.state.error, AuthError.wrongCredentials);
      expect(cubit.state.signedIn, isFalse);
    });

    test('Google sign-in succeeds and maps failure', () async {
      final success = AuthCubit(FakeAuthService());
      addTearDown(success.close);
      await Future<void>.delayed(Duration.zero);
      await success.signInWithGoogle();
      expect(success.state.user?.email, 'google@example.com');

      final failure = AuthCubit(_GoogleFailureAuthService());
      addTearDown(failure.close);
      await Future<void>.delayed(Duration.zero);
      await failure.signInWithGoogle();
      expect(failure.state.error, AuthError.googleFailed);
    });

    test('Google cancellation is a distinct auth error', () async {
      final cubit = AuthCubit(_GoogleCancelledAuthService());
      addTearDown(cubit.close);
      await Future<void>.delayed(Duration.zero);
      await cubit.signInWithGoogle();
      expect(cubit.state.error, AuthError.googleCancelled);
      expect(cubit.state.signedIn, isFalse);
    });
  });

  group('LoginScreen', () {
    testWidgets('signs in with a valid email and password', (tester) async {
      final cubit = await _pumpLogin(tester);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('EMAIL ADDRESS'), findsOneWidget);
      expect(find.text('PASSWORD'), findsOneWidget);

      await _enter(tester, 0, testAuthEmail);
      await _enter(tester, 1, testAuthPassword);
      await _tap(tester, find.text('Sign in'));

      expect(cubit.state.user?.email, testAuthEmail);
      expect(find.text('Email or password is incorrect.'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('signs in with Google', (tester) async {
      final cubit = await _pumpLogin(tester);
      await _tap(tester, find.text('Continue with Google'));
      expect(cubit.state.user?.email, 'google@example.com');
      expect(tester.takeException(), isNull);
    });

    testWidgets('validates email and required password before signing in', (
      tester,
    ) async {
      await _pumpLogin(tester);

      await _tap(tester, find.text('Sign in'));
      expect(find.text('Enter your email address'), findsOneWidget);

      await _enter(tester, 0, 'not-an-email');
      await _enter(tester, 1, 'password1');
      await _tap(tester, find.text('Sign in'));
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows an auth error that clears when a field changes', (
      tester,
    ) async {
      final cubit = await _pumpLogin(tester);
      await _enter(tester, 0, testAuthEmail);
      await _enter(tester, 1, 'wrong-password');
      await _tap(tester, find.text('Sign in'));

      expect(find.text('Email or password is incorrect.'), findsOneWidget);
      expect(cubit.state.error, AuthError.wrongCredentials);

      await _enter(tester, 1, testAuthPassword);
      expect(find.text('Email or password is incorrect.'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('toggles password visibility', (tester) async {
      await _pumpLogin(tester);
      var password = tester.widget<EditableText>(
        find.byType(EditableText).at(1),
      );
      expect(password.obscureText, isTrue);

      await _tap(tester, find.text('Show'));
      password = tester.widget<EditableText>(find.byType(EditableText).at(1));
      expect(password.obscureText, isFalse);

      await _tap(tester, find.text('Hide'));
      password = tester.widget<EditableText>(find.byType(EditableText).at(1));
      expect(password.obscureText, isTrue);
    });

    testWidgets('creates an account after validating all fields', (
      tester,
    ) async {
      final cubit = await _pumpLogin(tester);
      await _tap(tester, find.text('Create an account'));
      expect(find.text('FULL NAME'), findsOneWidget);

      await _tap(tester, find.text('Create account'));
      expect(find.text('Enter your name'), findsOneWidget);

      await _enter(tester, 0, 'Ada Example');
      await _enter(tester, 1, 'ada@example.com');
      await _enter(tester, 2, testAuthPassword);
      await _tap(tester, find.text('Create account'));

      expect(cubit.state.user?.email, 'ada@example.com');
      expect(cubit.state.user?.name, 'Ada Example');
      expect(tester.takeException(), isNull);
    });

    testWidgets('password reset gives a privacy-safe confirmation', (
      tester,
    ) async {
      await _pumpLogin(tester);
      await _tap(tester, find.text('Forgot password?'));
      expect(find.text('Reset password'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);

      await _enter(tester, 0, testAuthEmail);
      await _tap(tester, find.text('Send reset link'));

      final confirmation = tester.widget<Text>(
        find.byKey(const ValueKey('auth-notice')),
      );
      expect(
        confirmation.data,
        'If an account exists for this email, password reset instructions have been sent.',
      );
      expect(confirmation.data, isNot(contains(testAuthEmail)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('disables sign-in while the service is waiting', (
      tester,
    ) async {
      final service = _DelayedAuthService();
      await _pumpLogin(tester, service: service);
      await _enter(tester, 0, testAuthEmail);
      await _enter(tester, 1, testAuthPassword);

      await tester.tap(find.text('Sign in'));
      await tester.pump();
      await service.started.future;
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Sign in'),
      );
      expect(button.onPressed, isNull);

      service.release.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'fits the smallest phone with keyboard up, ${brightness.name}',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _pumpLogin(tester, small: true);
          addTearDown(tester.view.resetViewInsets);

          tester.view.viewInsets = const FakeViewPadding(bottom: 280);
          await tester.pumpAndSettle();
          final field = find.byType(TextFormField).first;
          await tester.ensureVisible(field);
          expect(tester.getBottomLeft(field).dy, lessThanOrEqualTo(640 - 280));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}

class _DelayedAuthService extends FakeAuthService {
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> signIn({required String email, required String password}) async {
    started.complete();
    await release.future;
    await super.signIn(email: email, password: password);
  }
}

class _GoogleFailureAuthService extends FakeAuthService {
  @override
  Future<void> signInWithGoogle() =>
      Future<void>.error(const AuthFailure(AuthError.googleFailed));
}

class _GoogleCancelledAuthService extends FakeAuthService {
  @override
  Future<void> signInWithGoogle() =>
      Future<void>.error(const AuthFailure(AuthError.googleCancelled));
}
