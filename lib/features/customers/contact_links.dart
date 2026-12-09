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

/// The digits of [phone]; a leading `00` international prefix is dropped.
/// Empty when there is no phone number.
String phoneDigits(String? phone) {
  final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  return digits.startsWith('00') ? digits.substring(2) : digits;
}

/// `tel:` link, keeping `+` for international numbers. Null without a number.
Uri? callUri(String? phone) {
  final digits = phoneDigits(phone);
  if (digits.isEmpty) return null;
  final international =
      phone!.trim().startsWith('+') || phone.trim().startsWith('00');
  return Uri(scheme: 'tel', path: international ? '+$digits' : digits);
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

/// `https://wa.me/<digits>`. Null without a number.
Uri? whatsAppUri(String? phone) {
  final digits = phoneDigits(phone);
  return digits.isEmpty ? null : Uri.https('wa.me', '/$digits');
}
