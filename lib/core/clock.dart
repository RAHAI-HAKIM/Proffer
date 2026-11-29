class AppClock {
  /// Fixed for the MVP so dummy data matches the design. Mid release: DateTime.now.
  static DateTime Function() now = () => DateTime(2026, 6, 24, 9);
  static DateTime get today {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }
}
