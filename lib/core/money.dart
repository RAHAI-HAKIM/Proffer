/// Money is always an `int` number of cents.
library;

/// `$8,930`, or `$8,930.00` with [decimals].
String formatMoney(int cents, {bool decimals = false}) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final whole = (abs ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final frac = (abs % 100).toString().padLeft(2, '0');
  final showFrac = decimals || abs % 100 != 0;
  return '$sign\$$whole${showFrac ? '.$frac' : ''}';
}

/// `$18.6k` from one thousand dollars up, otherwise like [formatMoney].
String formatCompact(int cents) => cents >= 100000
    ? '\$${(cents / 100000).toStringAsFixed(1)}k'
    : formatMoney(cents);

/// `"$1,250.50"` becomes `125050`. Returns null when the text is not an amount.
int? parseCents(String input) {
  final s = input.replaceAll(RegExp(r'[\$,\s]'), '');
  final m = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(s);
  if (m == null) return null;
  return int.parse(m[1]!) * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
}
