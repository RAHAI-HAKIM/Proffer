class AppClock {
  static DateTime Function() now = DateTime.now;
  static DateTime get today {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }
}
