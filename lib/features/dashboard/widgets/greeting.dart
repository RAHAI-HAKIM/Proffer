import '../../../l10n/app_localizations.dart';
import '../../auth/auth_service.dart';

enum DayPart { morning, afternoon, evening, night }

/// Night 22:00–04:59, morning 05:00–11:59, afternoon 12:00–17:59,
/// evening 18:00–21:59.
DayPart dayPartOf(DateTime time) => switch (time.hour) {
  >= 22 || < 5 => DayPart.night,
  < 12 => DayPart.morning,
  < 18 => DayPart.afternoon,
  _ => DayPart.evening,
};

/// The first word of the user's name, or the start of their email address,
/// capitalised. Null when nobody is signed in.
String? greetingName(AuthUser? user) {
  if (user == null) return null;
  final name = user.name?.trim() ?? '';
  if (name.isNotEmpty) return name.split(RegExp(r'\s+')).first;
  final local = user.email.split('@').first.split(RegExp(r'[._+\-]')).first;
  if (local.isEmpty) return null;
  return local[0].toUpperCase() + local.substring(1);
}

/// "Good morning, Maya", or "Good morning" without a name.
String greeting(AppLocalizations l10n, DateTime now, String? name) {
  final part = dayPartOf(now);
  if (name == null) {
    return switch (part) {
      DayPart.morning => l10n.dashboardHelloMorning,
      DayPart.afternoon => l10n.dashboardHelloAfternoon,
      DayPart.evening => l10n.dashboardHelloEvening,
      DayPart.night => l10n.dashboardHelloNight,
    };
  }
  return switch (part) {
    DayPart.morning => l10n.dashboardGreetingMorning(name),
    DayPart.afternoon => l10n.dashboardGreetingAfternoon(name),
    DayPart.evening => l10n.dashboardGreetingEvening(name),
    DayPart.night => l10n.dashboardGreetingNight(name),
  };
}
