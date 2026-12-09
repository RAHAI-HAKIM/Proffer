// Helpers shared by the widget tests.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/app/app_services.dart';
import 'package:proffer/core/clock.dart';
import 'package:proffer/shared/widgets/widgets.dart';

const testAuthEmail = 'demo@example.com';
const testAuthPassword = 'password1';

Future<AppServices> signedInTestServices({String email = testAuthEmail}) async {
  final services = AppServices.fake();
  await services.auth.signIn(email: email, password: testAuthPassword);
  return services;
}

void useFixedClock() {
  AppClock.now = () => DateTime(2026, 6, 24, 9);
}

/// Loads the real fonts, so text takes the same room as on a phone.
Future<void> loadFonts() async {
  const families = {
    AppFonts.wordmark: ['CormorantGaramond-SemiBold'],
    AppFonts.heading: ['Manrope-Bold', 'Manrope-ExtraBold'],
    AppFonts.body: ['DMSans-Regular', 'DMSans-Medium', 'DMSans-Bold'],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}

/// Sizes the test screen like a phone; [small] is the smallest the app fits.
void usePhone(WidgetTester tester, {bool small = false}) {
  tester.view.physicalSize = small
      ? const Size(360, 640)
      : const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
