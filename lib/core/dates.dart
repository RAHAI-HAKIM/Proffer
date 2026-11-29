import 'package:intl/intl.dart';

/// Strips the time of day, for fields that hold a date only.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// `Jun 24, 2026`
String formatDate(DateTime date) => DateFormat('MMM dd, yyyy').format(date);

/// `Wednesday, 24 June`
String formatLongDate(DateTime date) => DateFormat('EEEE, d MMMM').format(date);

/// `June`
String formatMonthName(DateTime date) => DateFormat('MMMM').format(date);

/// `JUN`, for chart axis labels.
String formatMonthShort(DateTime date) =>
    DateFormat('MMM').format(date).toUpperCase();
