// Settings and sign-in, through the whole app: the theme choice, sign out, and
// the first run from the sign-in screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:proffer/app/app.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/app/settings_store.dart';
import 'package:proffer/features/auth/auth_service.dart';
import 'package:proffer/features/auth/screens/login_screen.dart';
import 'package:proffer/features/dashboard/screens/dashboard_screen.dart';
import 'package:proffer/features/notifications/push_service.dart';
import 'package:proffer/features/payments/screens/payments_screen.dart';
import 'package:proffer/shared/widgets/widgets.dart';

import 'support/test_support.dart';

const _email = testAuthEmail;

Future<void> _pumpApp(
  WidgetTester tester, {
  String? signedInEmail = _email,
  bool small = false,
  AppServices? services,
}) async {
  usePhone(tester, small: small);
  final appServices = services ?? AppServices.fake();
  if (signedInEmail != null) {
    await appServices.auth.signIn(
      email: signedInEmail,
      password: testAuthPassword,
    );
  }
  await tester.pumpWidget(ProfferApp(services: appServices));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder get _settingsButton =>
    find.byWidgetPredicate((w) => w is AppIcon && w.name == AppIcons.settings);

class _OrderedAuthService implements AuthService {
  _OrderedAuthService(this.delegate, this.events);

  final AuthService delegate;
  final List<String> events;

  @override
  Stream<AuthUser?> get user => delegate.user;

  @override
  Future<void> signIn({required String email, required String password}) =>
      delegate.signIn(email: email, password: password);

  @override
  Future<void> signInWithGoogle() => delegate.signInWithGoogle();

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => delegate.signUp(name: name, email: email, password: password);

  @override
  Future<void> resetPassword(String email) => delegate.resetPassword(email);

  @override
  Future<void> signOut() {
    events.add('signOut');
    return delegate.signOut();
  }
}

class _OrderedPushService extends NoopPushService {
  _OrderedPushService(this.events);

  final List<String> events;

  @override
  Future<void> stop() async {
    events.add('stopPush');
  }
}

Future<void> _openSettings(WidgetTester tester) async {
  await _tap(tester, _settingsButton);
  expect(find.text('Appearance and account'), findsOneWidget);
}

Future<void> _signIn(WidgetTester tester, {String email = _email}) async {
  await tester.enterText(find.byType(TextFormField).first, email);
  await tester.enterText(find.byType(TextFormField).last, testAuthPassword);
  await _tap(tester, find.text('Sign in'));
}

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

void main() {
  setUpAll(loadFonts);

  for (final phone in Brightness.values) {
    final other = phone == Brightness.light
        ? Brightness.dark
        : Brightness.light;
    testWidgets('on a ${phone.name} phone, Settings can force ${other.name} '
        'and then go back to the system theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = phone;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpApp(tester);
      expect(_brightness(tester), phone);

      await _openSettings(tester);
      await _tap(
        tester,
        find.text(other == Brightness.light ? 'Light' : 'Dark'),
      );
      expect(find.text('Appearance and account'), findsNothing);
      expect(_brightness(tester), other);
      expect(find.byType(DashboardScreen), findsOneWidget);

      await _openSettings(tester);
      await _tap(
        tester,
        find.text(phone == Brightness.light ? 'Light' : 'Dark'),
      );
      expect(_brightness(tester), phone);

      await _openSettings(tester);
      await _tap(
        tester,
        find.text(other == Brightness.light ? 'Light' : 'Dark'),
      );
      await _openSettings(tester);
      await _tap(tester, find.text('System default').first);
      expect(_brightness(tester), phone);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the chosen theme shows a check and survives a change of tab', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final services = AppServices.fake();
    await _pumpApp(tester, services: services);

    await _openSettings(tester);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byWidgetPredicate(
          (w) => w is AppIcon && w.name == AppIcons.check,
        ),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.text('Light'));
    expect(services.settings.themeMode, ThemeMode.light);

    await _tap(tester, find.text('Payments').last);
    expect(find.byType(PaymentsScreen), findsOneWidget);
    expect(_brightness(tester), Brightness.light);
  });

  testWidgets('the saved theme is applied when the app starts', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final services = AppServices.fake();
    await services.settings.setThemeMode(ThemeMode.light);

    await _pumpApp(tester, services: services);

    expect(_brightness(tester), Brightness.light);
  });

  testWidgets('the settings sheet opens between the header and the bar', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tap(tester, find.text('Payments').last);
    await _openSettings(tester);

    expect(
      tester.getTopLeft(find.text('Settings')).dy,
      greaterThan(tester.getBottomLeft(find.byType(ProfferHeader)).dy),
    );
    expect(
      tester.getBottomLeft(find.byType(BottomSheet)).dy,
      lessThan(tester.getTopLeft(find.text('Payments').last).dy),
    );

    // Back closes the sheet and stays on the tab.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Appearance and account'), findsNothing);
    expect(find.byType(PaymentsScreen), findsOneWidget);
  });

  testWidgets('repeated settings taps do not stack and tab changes close it', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openSettings(tester);
    await _tap(tester, _settingsButton);
    await _tap(tester, _settingsButton);

    expect(find.text('Appearance and account'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);

    await _tap(tester, find.text('Payments').last);
    expect(find.text('Appearance and account'), findsNothing);
    expect(find.byType(PaymentsScreen), findsOneWidget);

    await _tap(tester, find.text('Overview').last);
    expect(find.text('Appearance and account'), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-in settings show sync and push status tiles', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openSettings(tester);

    expect(find.text('Cloud sync'), findsOneWidget);
    expect(find.text('Waiting to sync'), findsOneWidget);
    expect(find.text('Push notifications'), findsOneWidget);
    expect(find.textContaining('No token yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the header keeps its height with the settings button', (
    tester,
  ) async {
    await _pumpApp(tester);
    final height = tester.getSize(find.byType(ProfferHeader)).height;
    // 48 tap target + 2 + 2 padding + 1 border; the old header was 52.
    expect(height, lessThanOrEqualTo(56));
  });

  testWidgets(
    'the first run starts at sign-in, and signing in opens Overview',
    (tester) async {
      await _pumpApp(tester, signedInEmail: null);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(ProfferHeader), findsNothing);
      expect(find.byType(DashboardScreen), findsNothing);

      await _signIn(tester);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(ProfferHeader), findsOneWidget);

      await _openSettings(tester);
      expect(find.text(_email), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sign out returns to sign-in, and the next sign-in opens Overview',
    (tester) async {
      await _pumpApp(tester);
      await _tap(tester, find.text('Payments').last);
      expect(find.byType(PaymentsScreen), findsOneWidget);

      await _openSettings(tester);
      await _tap(tester, find.text('Sign out'));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(PaymentsScreen), findsNothing);

      await _signIn(tester, email: 'second@example.com');
      expect(find.byType(DashboardScreen), findsOneWidget);
      await _openSettings(tester);
      expect(find.text('second@example.com'), findsOneWidget);
    },
  );

  testWidgets('removes the push token before signing out', (tester) async {
    final base = AppServices.fake();
    await base.auth.signIn(email: testAuthEmail, password: testAuthPassword);
    final events = <String>[];
    final services = AppServices(
      repositories: base.repositories,
      auth: _OrderedAuthService(base.auth, events),
      sync: base.sync,
      push: _OrderedPushService(events),
      intakeLinks: base.intakeLinks,
      settings: base.settings,
    );
    await _pumpApp(tester, services: services);

    await _openSettings(tester);
    await _tap(tester, find.text('Sign out'));

    expect(events.indexOf('stopPush'), lessThan(events.indexOf('signOut')));
  });

  testWidgets('the chosen theme also applies to the sign-in screen', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await _pumpApp(tester);

    await _openSettings(tester);
    await _tap(tester, find.text('Light'));
    await _openSettings(tester);
    await _tap(tester, find.text('Sign out'));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(_brightness(tester), Brightness.light);
  });

  testWidgets('signing out clears local data before the next sign-in', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _tap(tester, find.text('Customers').last);
    await _tap(tester, find.text('Add'));
    await tester.enterText(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(TextFormField),
          )
          .first,
      'Zed Testperson',
    );
    await _tap(tester, find.text('Add lead'));
    expect(find.text('Zed Testperson'), findsWidgets);

    // Lets the "added to leads" snackbar go, so it does not cover the sheet.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _openSettings(tester);
    await _tap(tester, find.text('Sign out'));
    await _signIn(tester);

    await _tap(tester, find.text('Customers').last);
    expect(find.text('Zed Testperson'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the settings sheet and sign-in fit the smallest phone', (
    tester,
  ) async {
    await _pumpApp(tester, small: true);
    await _openSettings(tester);
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Sign out'));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language selection localizes the shell and survives rebuild', (
    tester,
  ) async {
    final services = AppServices.fake();
    await _pumpApp(tester, services: services);

    await _openSettings(tester);
    await _tap(tester, find.byType(DropdownButton<AppLanguage>));
    await _tap(tester, find.text('Français').last);

    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('Le freelance, organisé.'), findsOneWidget);

    await tester.pumpWidget(ProfferApp(services: services));
    await tester.pumpAndSettle();
    expect(find.text('Clients'), findsOneWidget);

    await _tap(tester, _settingsButton);
    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('LANGUE'), findsOneWidget);
  });
}
