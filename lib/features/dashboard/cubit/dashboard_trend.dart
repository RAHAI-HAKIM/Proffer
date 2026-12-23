import '../../../domain/models.dart';

/// How the money collected this month so far compares with the same days of
/// last month, in tenths of a percent: `124` is +12.4%.
///
/// Same days, because a month that has just begun would otherwise always
/// look bad. On a month's last day all of last month counts, so none of it
/// is ever left out. Null when nothing came in then but something did now:
/// there is no percentage of zero.
int? collectedTrend(Iterable<Payment> payments, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  final monthStart = DateTime(day.year, day.month);
  final lastStart = DateTime(day.year, day.month - 1);
  final isLastDay = DateTime(day.year, day.month, day.day + 1).day == 1;
  final sameDay = DateTime(lastStart.year, lastStart.month, day.day);
  final lastEnd = isLastDay || !sameDay.isBefore(monthStart)
      ? monthStart
      : DateTime(sameDay.year, sameDay.month, sameDay.day + 1);

  int collected(DateTime from, DateTime before) => payments
      .where((p) => !p.date.isBefore(from) && p.date.isBefore(before))
      .fold(0, (sum, p) => sum + p.amountCents);

  final now = collected(monthStart, DateTime(day.year, day.month, day.day + 1));
  final before = collected(lastStart, lastEnd);
  if (before == 0) return now == 0 ? 0 : null;
  return ((now - before) * 1000 / before).round();
}
