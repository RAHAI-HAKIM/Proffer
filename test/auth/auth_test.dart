// Sign-in: the checks, the cubit and the two-step screen.
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/features/auth/cubit/auth_cubit.dart';
import 'package:proffer/features/auth/screens/login_screen.dart';
import 'package:proffer/l10n/app_localizations.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import '../support/test_support.dart';

Future<AuthCubit> _pumpLogin(WidgetTester tester, {bool small = false}) async {
  usePhone(tester, small: small);
  final cubit = AuthCubit();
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

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextFormField), text);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadFonts);

  group('checks', () {
    test('a phone number has 8 to 15 digits and may start with +', () {
      expect(validatePhone(''), 'Enter your phone number');
      expect(validatePhone('   '), 'Enter your phone number');
      expect(validatePhone('abc'), 'Enter a valid phone number');
      expect(validatePhone('12345'), 'Enter a valid phone number');
      expect(validatePhone('1' * 16), 'Enter a valid phone number');
      expect(validatePhone('+1 555 010 0100'), isNull);
      expect(validatePhone('(555) 010-0100'), isNull);
      expect(validatePhone('0555010100'), isNull);
    });

    test('a code has exactly 6 digits', () {
      expect(validateCode(''), 'Enter the 6-digit code');
      expect(validateCode('12345'), 'The code has 6 digits');
      expect(validateCode('1234567'), 'The code has 6 digits');
      expect(validateCode('12a456'), 'The code has 6 digits');
      expect(validateCode('123456'), isNull);
      expect(validateCode(' 123 456 '), isNull);
    });
  });

  group('AuthCubit', () {
    test('starts signed out', () {
      expect(AuthCubit().state.signedIn, isFalse);
    });

    test('can start signed in', () {
      final cubit = AuthCubit(signedInAs: '+1 555 010 0100');
      expect(cubit.state.signedIn, isTrue);
      expect(cubit.state.phone, '+1 555 010 0100');
    });

    test('a wrong code does not sign in', () {
      final cubit = AuthCubit();
      expect(cubit.signIn(phone: '+1 555 010 0100', code: '000000'), isFalse);
      expect(cubit.state.signedIn, isFalse);
    });

    test('the right code signs in, and signing out clears it', () {
      final cubit = AuthCubit();
      expect(cubit.signIn(phone: ' +1 555 010 0100 ', code: demoCode), isTrue);
      expect(cubit.state.phone, '+1 555 010 0100');
      cubit.signOut();
      expect(cubit.state.signedIn, isFalse);
    });
  });

  group('LoginScreen', () {
    testWidgets('asks for the number, then the code, then signs in', (
      tester,
    ) async {
      final cubit = await _pumpLogin(tester);
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Send code'), findsOneWidget);

      await _type(tester, '+1 555 010 0100');
      await _tap(tester, find.text('Send code'));
      expect(find.text('Enter your code'), findsOneWidget);
      expect(find.text('+1 555 010 0100'), findsOneWidget);
      expect(cubit.state.signedIn, isFalse);

      await _type(tester, demoCode);
      await _tap(tester, find.text('Sign in'));
      expect(cubit.state.phone, '+1 555 010 0100');
      expect(tester.takeException(), isNull);
    });

    testWidgets('does not move on without a valid number', (tester) async {
      await _pumpLogin(tester);

      await _tap(tester, find.text('Send code'));
      expect(find.text('Enter your phone number'), findsOneWidget);

      await _type(tester, 'abc');
      await _tap(tester, find.text('Send code'));
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      expect(find.text('Enter your code'), findsNothing);
    });

    testWidgets('a wrong code shows an error that clears when you type', (
      tester,
    ) async {
      final cubit = await _pumpLogin(tester);
      await _type(tester, '+1 555 010 0100');
      await _tap(tester, find.text('Send code'));

      await _type(tester, '000000');
      await _tap(tester, find.text('Sign in'));
      expect(find.text('That code is not right'), findsOneWidget);
      expect(cubit.state.signedIn, isFalse);

      await _type(tester, '00000');
      expect(find.text('That code is not right'), findsNothing);

      await _tap(tester, find.text('Sign in'));
      expect(find.text('The code has 6 digits'), findsOneWidget);
    });

    testWidgets('Change goes back to the number and clears the code', (
      tester,
    ) async {
      await _pumpLogin(tester);
      await _type(tester, '+1 555 010 0100');
      await _tap(tester, find.text('Send code'));
      await _type(tester, '123');

      await _tap(tester, find.text('Change'));
      expect(find.text('Welcome back'), findsOneWidget);

      await _tap(tester, find.text('Send code'));
      expect(find.text('Enter your code'), findsOneWidget);
      final code = tester.widget<TextFormField>(find.byType(TextFormField));
      expect(code.controller!.text, isEmpty);
    });

    for (final brightness in Brightness.values) {
      testWidgets(
        'fits the smallest phone with the keyboard up, ${brightness.name}',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _pumpLogin(tester, small: true);
          addTearDown(tester.view.resetViewInsets);

          for (final step in [0, 1]) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 280);
            await tester.pumpAndSettle();
            await tester.tap(find.byType(TextFormField));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'step $step');

            // The field and the button stay reachable above the keyboard.
            final field = find.byType(TextFormField);
            await tester.ensureVisible(field);
            expect(
              tester.getBottomLeft(field).dy,
              lessThanOrEqualTo(640 - 280),
            );

            tester.view.resetViewInsets();
            await tester.pumpAndSettle();
            if (step == 0) {
              await _type(tester, '+1 555 010 0100');
              await _tap(tester, find.text('Send code'));
            }
          }
        },
      );
    }
  });
}
