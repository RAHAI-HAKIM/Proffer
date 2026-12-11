import 'package:url_launcher/url_launcher.dart';

/// Opens a link in another app; false when nothing could open it.
typedef LinkOpener = Future<bool> Function(Uri uri);

Future<bool> openExternalLink(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// The country code added to local numbers, without `+` (Algeria).
// TODO(shared): becomes a "Default country code" setting once A's settings
// fixes are merged.
const defaultCountryCode = '213';

/// The number in international form, digits only and without `+` or `00`,
/// as WhatsApp and `tel:` need it. Empty when there is no number.
///
/// - `+213 666…` and `00213 666…` keep their country code;
/// - `+0666…` is a mistyped local number;
/// - a local number loses its leading `0` and gets [countryCode].
String internationalDigits(
  String? phone, {
  String countryCode = defaultCountryCode,
}) {
  final raw = (phone ?? '').trim();
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('00')) return digits.substring(2);
  if (raw.startsWith('+') && !digits.startsWith('0')) return digits;
  final local = digits.replaceFirst(RegExp('^0+'), '');
  return local.isEmpty ? '' : '$countryCode$local';
}

/// How a typed number is saved: `0666 66 66 66` becomes
/// `+213 666 66 66 66`; numbers with a country code keep it, with `+`.
String? normalizePhone(
  String? phone, {
  String countryCode = defaultCountryCode,
}) {
  final raw = (phone ?? '').trim();
  if (raw.isEmpty) return null;
  if (raw.startsWith('00')) return '+${raw.substring(2).trimLeft()}';
  if (raw.startsWith('+') && !raw.substring(1).trimLeft().startsWith('0')) {
    return raw;
  }
  final local = raw.replaceFirst(RegExp(r'^\+?\s*0+'), '').trimLeft();
  return local.isEmpty ? null : '+$countryCode $local';
}

/// `tel:+<country><number>`. Null without a number.
Uri? callUri(String? phone) {
  final digits = internationalDigits(phone);
  return digits.isEmpty ? null : Uri(scheme: 'tel', path: '+$digits');
}

/// `mailto:` link with the subject `Proffer – <service>`.
Uri? emailUri(String? email, {String? service}) {
  final address = email?.trim() ?? '';
  if (address.isEmpty) return null;
  final topic = service?.trim() ?? '';
  final subject = topic.isEmpty ? 'Proffer' : 'Proffer – $topic';
  // Spelled out so spaces become %20; queryParameters would write `+`.
  return Uri.parse(
    'mailto:${Uri.encodeComponent(address).replaceAll('%40', '@')}'
    '?subject=${Uri.encodeComponent(subject)}',
  );
}

/// `https://wa.me/<country><number>`. Null without a number.
Uri? whatsAppUri(String? phone) {
  final digits = internationalDigits(phone);
  return digits.isEmpty ? null : Uri.https('wa.me', '/$digits');
}
