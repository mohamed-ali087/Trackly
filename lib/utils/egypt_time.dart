/// Egypt time helpers.
///
/// Rule of the app: everything is STORED as a real instant (UTC) and only
/// converted to Egypt wall-clock time when it is DISPLAYED.
///
/// Egypt is UTC+2, and UTC+3 during daylight saving (since 2023: from the
/// last Friday of April 00:00 until the last Thursday of October 24:00).
library;

DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
  var d = DateTime.utc(year, month + 1, 0); // last day of the month, 00:00 UTC
  while (d.weekday != weekday) {
    d = d.subtract(const Duration(days: 1));
  }
  return d;
}

/// Offset of Egypt from UTC at the given instant.
Duration egyptOffsetAt(DateTime instant) {
  final u = instant.toUtc();
  if (u.year >= 2023) {
    // Starts Friday 00:00 (UTC+2) => Thursday 22:00 UTC.
    final start = _lastWeekdayOfMonth(
      u.year,
      DateTime.april,
      DateTime.friday,
    ).subtract(const Duration(hours: 2));
    // Ends Thursday 24:00 (UTC+3) => Thursday 21:00 UTC.
    final end = _lastWeekdayOfMonth(
      u.year,
      DateTime.october,
      DateTime.thursday,
    ).add(const Duration(hours: 21));
    if (!u.isBefore(start) && u.isBefore(end)) {
      return const Duration(hours: 3);
    }
  }
  return const Duration(hours: 2);
}

/// Converts any instant to Egypt wall-clock time.
DateTime toEgyptTime(DateTime instant) {
  final u = instant.toUtc();
  final w = u.add(egyptOffsetAt(u));
  return DateTime(
    w.year,
    w.month,
    w.day,
    w.hour,
    w.minute,
    w.second,
    w.millisecond,
  );
}

/// Parses a timestamp string coming from the database into Egypt time.
/// A string without any zone information is treated as UTC.
DateTime parseToEgyptTime(String raw) {
  final s = raw.trim();
  final hasTime = RegExp(r'[T ]\d{2}:\d{2}').hasMatch(s);
  final hasZone = hasTime && RegExp(r'(Z|[+-]\d{2}(:?\d{2})?)$').hasMatch(s);
  var d = DateTime.parse(s);
  if (!d.isUtc && !hasZone) {
    d = DateTime.utc(
      d.year,
      d.month,
      d.day,
      d.hour,
      d.minute,
      d.second,
      d.millisecond,
    );
  }
  return toEgyptTime(d);
}

/// Current time in Egypt (wall-clock).
DateTime egyptNow() => toEgyptTime(DateTime.now().toUtc());

/// Converts an Egypt wall-clock time back to the real UTC instant.
DateTime egyptWallToUtc(DateTime wall) {
  final asUtc = DateTime.utc(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
    wall.millisecond,
  );
  final dst = asUtc.subtract(const Duration(hours: 3));
  if (egyptOffsetAt(dst) == const Duration(hours: 3)) return dst;
  return asUtc.subtract(const Duration(hours: 2));
}
